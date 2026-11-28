import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/usuario.dart';
import 'package:locus_mobile/providers/sessao_provider.dart';
import 'package:locus_mobile/repositories/login_google_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_auth_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_servico_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';
import 'package:locus_mobile/repositories/supabase/supabase_login_google_repository.dart';
import 'package:locus_mobile/screens/auth/login_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthChangeEvent, AuthException, AuthState, Session, User;

// Login com Google (Parte 1). O Google de verdade só funciona no celular,
// com o Supabase; aqui um "Google falso" testa o que o app faz com a
// resposta, e os testes de SQL conferem o schema.sql e a migração 002.

const _paciente = Usuario(
  id: 500000,
  nome: 'Ana Google',
  email: 'ana@gmail.com',
  telefone: '',
  tipoUsuario: TipoUsuario.comunidadeExterna,
);

class _GoogleFalso implements LoginGoogleRepository {
  _GoogleFalso({this.devolve = _paciente, this.erro});

  final Usuario devolve;
  final RepositoryException? erro;
  int saidas = 0;

  @override
  Future<Usuario> entrar() async {
    if (erro != null) throw erro!;
    return devolve;
  }

  @override
  Future<void> sair() async => saidas++;
}

void main() {
  late MockDatabase db;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
    GoogleFonts.config.allowRuntimeFetching = false; // sem internet nos testes
  });

  setUp(() {
    MockDatabase.atraso = Duration.zero;
    db = criarDadosDeExemplo();
  });

  SessaoProvider sessao({LoginGoogleRepository? google}) => SessaoProvider(
    authRepository: MockAuthRepository(db),
    servicoRepository: MockServicoRepository(db),
    loginGoogle: google,
  );

  group('SessaoProvider com Google', () {
    test('sem Supabase, o Google não está disponível', () async {
      final s = sessao();
      expect(s.aceitaGoogle, isFalse);
      await expectLater(
        s.entrarComGoogle(),
        throwsA(isA<RepositoryException>()),
      );
      expect(s.logado, isFalse);
    });

    test('entra como paciente com a conta Google', () async {
      final s = sessao(google: _GoogleFalso());
      expect(s.aceitaGoogle, isTrue);
      await s.entrarComGoogle();
      expect(s.logado, isTrue);
      expect(s.isPrestador, isFalse);
      expect(s.usuario!.email, 'ana@gmail.com');
    });

    test('erro do Google aparece e a pessoa continua fora', () async {
      final s = sessao(
        google: _GoogleFalso(
          erro: const RepositoryException('Login com o Google cancelado.'),
        ),
      );
      await expectLater(
        s.entrarComGoogle(),
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Login com o Google cancelado.',
          ),
        ),
      );
      expect(s.logado, isFalse);
    });

    test('prestador não entra pelo Google', () async {
      final google = _GoogleFalso(
        devolve: const Usuario(
          id: 500001,
          nome: 'Prestador',
          email: 'p@gmail.com',
          telefone: '',
          tipoUsuario: TipoUsuario.profissional,
        ),
      );
      final s = sessao(google: google);
      await expectLater(
        s.entrarComGoogle(),
        throwsA(isA<RepositoryException>()),
      );
      expect(s.logado, isFalse);
      expect(google.saidas, 1);
    });

    test('sair também encerra a sessão do Google', () async {
      final google = _GoogleFalso();
      final s = sessao(google: google);
      await s.entrarComGoogle();
      await s.sair();
      expect(s.logado, isFalse);
      expect(google.saidas, 1);
    });
  });

  group('Tela de login', () {
    Future<void> abrir(WidgetTester tester, SessaoProvider s) async {
      // Mais larga que um celular: a letra dos testes é maior que a real.
      tester.view.physicalSize = const Size(1800, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: s,
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('sem Supabase, não mostra o botão do Google', (tester) async {
      await abrir(tester, sessao());
      expect(find.text('ENTRAR COM GOOGLE'), findsNothing);
    });

    testWidgets('com Google, o botão entra como paciente', (tester) async {
      final s = sessao(google: _GoogleFalso());
      await abrir(tester, s);
      await tester.tap(find.text('ENTRAR COM GOOGLE'));
      await tester.pumpAndSettle();
      expect(s.logado, isTrue);
    });

    testWidgets('erro do Google aparece na tela', (tester) async {
      final s = sessao(
        google: _GoogleFalso(
          erro: const RepositoryException('Login com o Google cancelado.'),
        ),
      );
      await abrir(tester, s);
      await tester.tap(find.text('ENTRAR COM GOOGLE'));
      await tester.pumpAndSettle();
      expect(find.text('Login com o Google cancelado.'), findsOneWidget);
    });
  });

  group('schema.sql x migração 002', () {
    final schema = File('supabase/schema.sql').readAsStringSync();
    final migracao = File('supabase/migracoes/002_login_google.sql')
        .readAsStringSync();

    String trecho(String sql, String inicio, String fim) {
      final i = sql.indexOf(inicio);
      expect(i, isNot(-1), reason: inicio);
      final f = sql.indexOf(fim, i);
      return sql.substring(i, f + fim.length).replaceAll('\r\n', '\n');
    }

    test('mesma tabela e mesma função nos dois arquivos', () {
      for (final (inicio, fim) in [
        (
          'create table if not exists perfil_paciente',
          'grant select on perfil_paciente to authenticated;',
        ),
        ('create or replace function entrar_com_google()', r'end $$;'),
      ]) {
        expect(trecho(migracao, inicio, fim), trecho(schema, inicio, fim));
      }
    });

    test('a migração não apaga dados', () {
      expect(migracao, isNot(contains('drop table')));
      expect(migracao, isNot(contains('truncate')));
    });

    test('o schema não apaga os perfis do Google', () {
      expect(schema, isNot(contains('drop table if exists perfil_paciente')));
    });

    test('só quem entrou com o Google chama entrar_com_google()', () {
      for (final sql in [schema, migracao]) {
        expect(
          sql,
          matches(
            RegExp(
              r'grant execute on function entrar_com_google\(\)\s+to authenticated;',
            ),
          ),
        );
        expect(
          sql,
          isNot(contains('entrar_com_google()                to anon')),
        );
      }
    });

    test('perfis do Google começam em 500000 (longe dos dados de exemplo)', () {
      expect(schema, contains('identity (start with 500000)'));
      final maiorExemplo = criarDadosDeExemplo().usuarios
          .map((u) => u.id)
          .reduce((a, b) => a > b ? a : b);
      expect(maiorExemplo, lessThan(500000));
    });
  });

  // A espera do login no navegador, com um "Supabase falso": um canal de
  // estados (como o onAuthStateChange) e um aviso de "voltou para o app".
  group('Espera do login no navegador', () {
    late StreamController<AuthState> estados;
    late StreamController<void> voltou;

    final entrou = AuthState(
      AuthChangeEvent.signedIn,
      Session(
        accessToken: 'token-de-teste',
        tokenType: 'bearer',
        user: const User(
          id: 'usuario-de-teste',
          appMetadata: {},
          userMetadata: {},
          aud: 'authenticated',
          createdAt: '2026-11-27T00:00:00Z',
        ),
      ),
    );

    setUp(() {
      estados = StreamController<AuthState>.broadcast();
      voltou = StreamController<void>.broadcast();
    });

    tearDown(() async {
      await estados.close();
      await voltou.close();
    });

    Future<void> aguardar({Future<bool> Function()? abrir}) =>
        aguardarLoginNoNavegador(
          estados: estados.stream,
          abrirNavegador: abrir ?? () async => true,
          voltouParaOApp: voltou.stream,
          tempoMaximo: const Duration(seconds: 2),
          esperaAoVoltar: const Duration(milliseconds: 100),
        );

    test('termina quando o Supabase avisa que entrou', () async {
      final espera = aguardar();
      await Future<void>.delayed(Duration.zero);
      estados.add(entrou);
      await espera;
    });

    test('erro do Supabase (ex.: secret errado) aparece na hora', () async {
      final espera = aguardar();
      await Future<void>.delayed(Duration.zero);
      voltou.add(null);
      estados.addError(const AuthException('Unable to exchange external code'));
      await expectLater(
        espera,
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Não foi possível entrar com o Google. Tente de novo.',
          ),
        ),
      );
    });

    test('erro de uma tentativa anterior não derruba a nova', () async {
      // O Supabase repete o último erro para quem começa a ouvir: ele chega
      // antes de o navegador abrir e deve ser ignorado.
      final abrir = Completer<bool>();
      final espera = aguardar(abrir: () => abrir.future);
      estados.addError(const AuthException('erro antigo'));
      await Future<void>.delayed(Duration.zero);
      abrir.complete(true);
      await Future<void>.delayed(Duration.zero);
      estados.add(entrou);
      await espera;
    });

    test('voltar ao app sem terminar o login é "cancelado"', () async {
      final espera = aguardar();
      await Future<void>.delayed(Duration.zero);
      voltou.add(null);
      await expectLater(
        espera,
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Login com o Google cancelado.',
          ),
        ),
      );
    });

    test('navegador que não abre mostra o erro', () async {
      await expectLater(
        aguardar(abrir: () async => false),
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.mensagem,
            'mensagem',
            'Não foi possível abrir a página do Google.',
          ),
        ),
      );
    });
  });
}
