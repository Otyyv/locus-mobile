import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/models/aviso.dart';
import 'package:locus_mobile/providers/avisos_provider.dart';
import 'package:locus_mobile/repositories/aviso_repository.dart';
import 'package:locus_mobile/repositories/cache/armazenamento_local.dart';
import 'package:locus_mobile/repositories/cache/cache_aviso_repository.dart';
import 'package:locus_mobile/repositories/cache/sem_conexao_aviso_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_aviso_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';

/// Origem que usa o mock do projeto, mas pode "perder a conexão".
class _OrigemAlternavel implements AvisoRepository {
  _OrigemAlternavel(this._mock);

  final AvisoRepository _mock;
  bool online = true;

  AvisoRepository get _atual =>
      online ? _mock : const SemConexaoAvisoRepository();

  @override
  Future<List<Aviso>> listar(int idUsuario) => _atual.listar(idUsuario);

  @override
  Future<void> marcarComoLido(int idAviso) => _atual.marcarComoLido(idAviso);

  @override
  Future<void> marcarTodosComoLidos(int idUsuario) =>
      _atual.marcarTodosComoLidos(idUsuario);
}

void main() {
  // Os dados de exemplo usam datas em português, como o app (main.dart).
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
  });

  final salvoEm = DateTime(2026, 11, 10, 9, 30);

  late MockAvisoRepository mock;
  late int idMaria;
  late _OrigemAlternavel origem;
  late CacheAvisoRepository repositorio;

  setUp(() {
    final banco = criarDadosDeExemplo();
    idMaria = banco.usuarios
        .firstWhere((u) => u.email == 'maria@exemplo.com')
        .id;
    mock = MockAvisoRepository(banco);
    origem = _OrigemAlternavel(mock);
    repositorio = CacheAvisoRepository(
      origem,
      ArmazenamentoEmMemoria(),
      relogio: () => salvoEm,
    );
  });

  test('com conexão, devolve os avisos atuais', () async {
    expect(await repositorio.listar(idMaria), isNotEmpty);
    expect(repositorio.copiaLocalDesde, isNull);
  });

  test('sem conexão, devolve a cópia salva e informa a data', () async {
    final atuais = await repositorio.listar(idMaria);
    origem.online = false;
    final copia = await repositorio.listar(idMaria);
    expect(copia.map((a) => a.id), atuais.map((a) => a.id));
    expect(repositorio.copiaLocalDesde, salvoEm);
  });

  test('sem conexão e sem cópia, repassa o erro', () async {
    origem.online = false;
    await expectLater(
      repositorio.listar(idMaria),
      throwsA(isA<RepositoryException>()),
    );
  });

  test('marcar como lido sem conexão: cópia atualiza e envia depois', () async {
    final alvo = (await repositorio.listar(idMaria)).firstWhere((a) => !a.lido);
    origem.online = false;
    await repositorio.marcarComoLido(alvo.id);

    final copia = await repositorio.listar(idMaria);
    expect(copia.firstWhere((a) => a.id == alvo.id).lido, isTrue);

    origem.online = true;
    final atuais = await mock.listar(idMaria);
    expect(atuais.firstWhere((a) => a.id == alvo.id).lido, isFalse);
    await repositorio.listar(idMaria); // conexão voltou: envia a fila
    final depois = await mock.listar(idMaria);
    expect(depois.firstWhere((a) => a.id == alvo.id).lido, isTrue);
  });

  test('marcar todos sem conexão também é enviado depois', () async {
    await repositorio.listar(idMaria);
    origem.online = false;
    await repositorio.marcarTodosComoLidos(idMaria);
    expect((await repositorio.listar(idMaria)).every((a) => a.lido), isTrue);

    origem.online = true;
    await repositorio.listar(idMaria);
    expect((await mock.listar(idMaria)).every((a) => a.lido), isTrue);
  });

  test('tela recebe a cópia e zera os não lidos sem conexão', () async {
    final provider = AvisosProvider(repositorio, idMaria);
    await provider.carregar();
    expect(provider.copiaLocalDesde, isNull);

    origem.online = false;
    await provider.marcarTodosComoLidos();
    expect(provider.copiaLocalDesde, salvoEm);
    expect(provider.naoLidos, 0);
  });
}
