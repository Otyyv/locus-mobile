import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/mock_database.dart';
import '../../models/enums.dart';
import '../../models/usuario.dart';
import '../login_google_repository.dart';
import '../repository_exception.dart';
import 'supabase_erros.dart';

/// Login com Google pelo Supabase Auth, pelo navegador.
///
/// Como funciona:
/// 1. O app abre a página do Google no navegador do celular.
/// 2. Depois de escolher a conta, o Google volta para o Supabase, e o
///    Supabase volta para o app pelo endereço [enderecoDeRetorno]
///    (declarado no AndroidManifest.xml).
/// 3. O `supabase_flutter` recebe esse retorno sozinho e cria a sessão.
/// 4. O app chama a função `entrar_com_google()` do banco, que devolve
///    (ou cria, na primeira vez) o perfil do paciente.
///
/// Login, lista de espera e avisos continuam no mock, então o paciente
/// também é copiado para o [espelho] (o banco em memória).
class SupabaseLoginGoogleRepository implements LoginGoogleRepository {
  SupabaseLoginGoogleRepository(
    this._cliente,
    this._espelho, {
    this.tempoMaximo = const Duration(minutes: 3),
    this.esperaAoVoltar = const Duration(seconds: 10),
  });

  final SupabaseClient _cliente;
  final MockDatabase _espelho;

  /// Tempo máximo para a pessoa terminar o login no navegador.
  final Duration tempoMaximo;

  /// Ao voltar para o app sem terminar (ex.: apertou "voltar" no
  /// navegador), espera este tempo antes de desistir. O retorno normal
  /// também "volta para o app", e trocar o código pela sessão leva uns
  /// segundos.
  final Duration esperaAoVoltar;

  /// Endereço para onde o Supabase manda a pessoa depois do Google.
  /// Precisa estar em Authentication → URL Configuration → Redirect URLs.
  static const enderecoDeRetorno = 'vitta://login-callback';

  @override
  Future<Usuario> entrar() => chamarSupabase(() async {
    try {
      if (_cliente.auth.currentSession == null) await _abrirGoogle();
      final linha = Map<String, dynamic>.from(
        await _cliente.rpc('entrar_com_google') as Map,
      );
      final usuario = Usuario(
        id: linha['id_usuario'] as int,
        nome: linha['nome'] as String,
        email: linha['email'] as String,
        telefone: linha['telefone'] as String? ?? '',
        tipoUsuario: TipoUsuario.comunidadeExterna,
      );
      _copiarParaEspelho(usuario);
      return usuario;
    } on AuthException {
      throw const RepositoryException(
        'Não foi possível entrar com o Google. Tente de novo.',
      );
    }
  });

  @override
  Future<void> sair() async {
    if (_cliente.auth.currentSession == null) return;
    try {
      await _cliente.auth.signOut();
    } on Exception {
      // Sem internet: a sessão local some mesmo assim.
    }
  }

  Future<void> _abrirGoogle() async {
    // Avisa quando a pessoa volta do navegador para o app.
    final voltou = StreamController<void>.broadcast();
    final ciclo = AppLifecycleListener(onResume: () => voltou.add(null));
    try {
      await aguardarLoginNoNavegador(
        estados: _cliente.auth.onAuthStateChange,
        abrirNavegador: () => _cliente.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: enderecoDeRetorno,
        ),
        voltouParaOApp: voltou.stream,
        tempoMaximo: tempoMaximo,
        esperaAoVoltar: esperaAoVoltar,
      );
    } finally {
      ciclo.dispose();
      await voltou.close();
    }
  }

  void _copiarParaEspelho(Usuario usuario) {
    _espelho.usuarios
      ..removeWhere((u) => u.id == usuario.id)
      ..add(usuario);
  }
}

/// Abre o navegador e espera o login terminar. Fica fora da classe para
/// ser testada sem o Supabase de verdade (test/login_google_test.dart).
///
/// - [estados]: o `onAuthStateChange` do Supabase. Deu certo quando chega
///   um `signedIn` com sessão. Se o Supabase não conseguir trocar o código
///   do Google pela sessão (ex.: Client secret errado no painel), ele manda
///   um **erro** por este mesmo canal, e a mensagem aparece na hora.
/// - [voltouParaOApp]: avisa quando a pessoa volta para o app. Se o login
///   não terminar em [esperaAoVoltar], ela desistiu no navegador.
///
/// Cuidado: o canal do Supabase repete o último evento (ou erro) para quem
/// começa a ouvir. Por isso, tudo o que chega antes de o navegador abrir é
/// de uma tentativa anterior e é ignorado.
Future<void> aguardarLoginNoNavegador({
  required Stream<AuthState> estados,
  required Future<bool> Function() abrirNavegador,
  required Stream<void> voltouParaOApp,
  Duration tempoMaximo = const Duration(minutes: 3),
  Duration esperaAoVoltar = const Duration(seconds: 10),
}) async {
  final concluiu = Completer<void>();
  // Evita "erro não tratado" se a falha chegar antes do `await` lá embaixo.
  concluiu.future.ignore();
  var navegadorAberto = false;
  Timer? desistir;

  void falhar(String mensagem) {
    if (!concluiu.isCompleted) {
      concluiu.completeError(RepositoryException(mensagem));
    }
  }

  final inscricao = estados.listen(
    (estado) {
      if (navegadorAberto &&
          estado.event == AuthChangeEvent.signedIn &&
          estado.session != null &&
          !concluiu.isCompleted) {
        concluiu.complete();
      }
    },
    onError: (Object _) {
      if (navegadorAberto) {
        falhar('Não foi possível entrar com o Google. Tente de novo.');
      }
    },
  );
  final voltas = voltouParaOApp.listen((_) {
    if (!navegadorAberto) return;
    desistir?.cancel();
    desistir = Timer(
      esperaAoVoltar,
      () => falhar('Login com o Google cancelado.'),
    );
  });

  try {
    if (!await abrirNavegador()) {
      throw const RepositoryException(
        'Não foi possível abrir a página do Google.',
      );
    }
    navegadorAberto = true;
    await concluiu.future.timeout(
      tempoMaximo,
      onTimeout: () => throw const RepositoryException(
        'O login com o Google não foi concluído. Tente de novo.',
      ),
    );
  } finally {
    desistir?.cancel();
    await voltas.cancel();
    await inscricao.cancel();
  }
}
