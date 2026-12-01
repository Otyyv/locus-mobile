import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/providers/lista_espera_prestador_provider.dart';
import 'package:locus_mobile/repositories/mock/mock_lista_espera_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_servico_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';

// Testes da Parte 4: lista de espera vista pelo prestador.
// Rode só este arquivo com: flutter test test/lista_espera_prestador_test.dart

const joao = 2;
const psicoIndividual = 11; // esgotado, com 3 pessoas na fila
const manicure = 15; // tem vagas livres

void main() {
  late MockDatabase db;
  late MockServicoRepository servicos;
  late MockListaEsperaRepository filas;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    MockDatabase.atraso = Duration.zero; // testes sem espera
  });

  // Antes de cada teste: dados de exemplo novinhos, para um teste não
  // atrapalhar o outro.
  setUp(() {
    db = criarDadosDeExemplo();
    servicos = MockServicoRepository(db);
    filas = MockListaEsperaRepository(db);
  });

  // Depois de cada teste: desliga a falha de rede, caso algum teste a ligue.
  tearDown(() => MockDatabase.simularFalhaDeRede = false);

  /// Fecha todos os horários livres do serviço (simula a agenda lotada).
  Future<void> fecharHorariosLivres(int idOferta) async {
    final horarios = await servicos.listarHorarios(idOferta);
    for (final h in horarios.where((h) => h.livre)) {
      await servicos.fecharHorario(h.id);
    }
  }

  group('MockListaEsperaRepository (visão do prestador)', () {
    test('lista a fila em ordem de chegada, com posições 1, 2, 3', () async {
      final fila = await filas.listarDoServico(psicoIndividual);

      expect(fila.map((i) => i.posicao), [1, 2, 3]);
      for (var i = 1; i < fila.length; i++) {
        final anterior = fila[i - 1].entrada.dataEntrada;
        expect(fila[i].entrada.dataEntrada.isBefore(anterior), isFalse);
      }
    });

    test('oferecer de novo pula quem já recebeu a vaga', () async {
      await filas.oferecerVagaAoPrimeiro(psicoIndividual);
      await filas.oferecerVagaAoPrimeiro(psicoIndividual);

      final fila = await filas.listarDoServico(psicoIndividual);
      expect(fila.map((i) => i.entrada.status), [
        StatusListaEspera.vagaOfertada,
        StatusListaEspera.vagaOfertada,
        StatusListaEspera.aguardando,
      ]);
    });

    test('não oferece vaga quando não há horário livre', () async {
      await fecharHorariosLivres(psicoIndividual);

      await expectLater(
        filas.oferecerVagaAoPrimeiro(psicoIndividual),
        throwsA(isA<RepositoryException>()),
      );
      // Ninguém da fila pode ter recebido a vaga.
      final fila = await filas.listarDoServico(psicoIndividual);
      expect(
        fila.every((i) => i.entrada.status == StatusListaEspera.aguardando),
        isTrue,
      );
    });

    test('não oferece vaga quando ninguém está aguardando', () async {
      for (var i = 0; i < 3; i++) {
        await filas.oferecerVagaAoPrimeiro(psicoIndividual);
      }

      await expectLater(
        filas.oferecerVagaAoPrimeiro(psicoIndividual),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('quem sai da fila some da lista e os outros sobem', () async {
      final antes = await filas.listarDoServico(psicoIndividual);
      final segundo = antes[1].paciente.id;

      await filas.sair(antes.first.id);

      final depois = await filas.listarDoServico(psicoIndividual);
      expect(depois, hasLength(2));
      expect(depois.first.paciente.id, segundo);
      expect(depois.first.posicao, 1);
      expect(db.entradaFila(antes.first.id).status, StatusListaEspera.desistiu);

      // Sair duas vezes não é permitido.
      await expectLater(
        filas.sair(antes.first.id),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('novo paciente na fila avisa o prestador', () async {
      final avisosAntes = db.avisos.length;

      await filas.entrar(
        idUsuario: joao,
        idInstituicaoServico: psicoIndividual,
      );

      final novos = db.avisos.skip(avisosAntes);
      // Um aviso para o paciente e pelo menos um para o(s) profissional(is).
      expect(novos.where((a) => a.idUsuario == joao), hasLength(1));
      expect(novos.where((a) => a.idUsuario != joao), isNotEmpty);
    });

    test('serviço com vagas livres não aceita entrar na fila', () async {
      await expectLater(
        filas.entrar(idUsuario: joao, idInstituicaoServico: manicure),
        throwsA(isA<RepositoryException>()),
      );
    });

    test(
      'prestador tira paciente da fila: ele é avisado e os outros sobem',
      () async {
        final antes = await filas.listarDoServico(psicoIndividual);
        final removido = antes[1];
        final terceiro = antes[2].paciente.id;
        final avisosAntes = db.avisos.length;

        await filas.removerDaFila(removido.id);

        expect(db.entradaFila(removido.id).status, StatusListaEspera.desistiu);
        final depois = await filas.listarDoServico(psicoIndividual);
        expect(depois, hasLength(2));
        expect(depois[1].paciente.id, terceiro);
        expect(depois[1].posicao, 2);

        final novos = db.avisos.skip(avisosAntes);
        expect(
          novos.where(
            (a) =>
                a.idUsuario == removido.paciente.id &&
                a.tipo == TipoAviso.listaEspera,
          ),
          hasLength(1),
        );
      },
    );

    test('tirar quem recebeu a vaga passa a vaga para o próximo', () async {
      await filas.oferecerVagaAoPrimeiro(psicoIndividual);
      final antes = await filas.listarDoServico(psicoIndividual);
      final comVaga = antes.first;

      await filas.removerDaFila(comVaga.id);

      // Sem o prestador oferecer de novo, o próximo já recebe a vaga.
      final fila = await filas.listarDoServico(psicoIndividual);
      expect(fila.first.id, antes[1].id);
      expect(fila.first.entrada.status, StatusListaEspera.vagaOfertada);
      expect(fila[1].entrada.status, StatusListaEspera.aguardando);
    });

    test('paciente que desiste da vaga ofertada passa a vaga adiante', () async {
      await filas.oferecerVagaAoPrimeiro(psicoIndividual);
      final antes = await filas.listarDoServico(psicoIndividual);

      await filas.sair(antes.first.id);

      final fila = await filas.listarDoServico(psicoIndividual);
      expect(fila.first.id, antes[1].id);
      expect(fila.first.entrada.status, StatusListaEspera.vagaOfertada);
    });

    test('quem sai sem ter recebido a vaga não muda a vez dos outros', () async {
      final antes = await filas.listarDoServico(psicoIndividual);

      await filas.sair(antes.last.id);

      final fila = await filas.listarDoServico(psicoIndividual);
      expect(
        fila.map((i) => i.entrada.status),
        everyElement(StatusListaEspera.aguardando),
      );
    });

    test('não tira da fila quem já saiu', () async {
      final primeiro = (await filas.listarDoServico(psicoIndividual)).first;
      await filas.removerDaFila(primeiro.id);

      await expectLater(
        filas.removerDaFila(primeiro.id),
        throwsA(isA<RepositoryException>()),
      );
    });
  });

  group('ListaEsperaPrestadorProvider', () {
    late ListaEsperaPrestadorProvider provider;

    setUp(() {
      provider = ListaEsperaPrestadorProvider(filas, servicos, psicoIndividual);
    });

    tearDown(() => provider.dispose());

    test('carregar preenche a fila, o serviço e os horários livres', () async {
      await provider.carregar();

      expect(provider.erro, isNull);
      expect(provider.carregando, isFalse);
      expect(provider.servico?.oferta.id, psicoIndividual);
      expect(provider.fila, hasLength(3));
      expect(provider.horariosLivres, greaterThan(0));
      expect(provider.proximoAReceberVaga?.posicao, 1);
    });

    test('avisa a tela ao começar e ao terminar de carregar', () async {
      final estados = <bool>[];
      provider.addListener(() => estados.add(provider.carregando));

      await provider.carregar();

      expect(estados, [true, false]);
    });

    test('sem horários livres, o contador fica em zero', () async {
      await fecharHorariosLivres(psicoIndividual);

      await provider.carregar();

      expect(provider.horariosLivres, 0);
    });

    test('oferecer vaga atualiza a fila e passa para o próximo', () async {
      await provider.carregar();
      final primeiro = provider.proximoAReceberVaga!;

      await provider.oferecerVaga();

      expect(
        provider.fila.first.entrada.status,
        StatusListaEspera.vagaOfertada,
      );
      expect(provider.fila.first.id, primeiro.id);
      expect(provider.proximoAReceberVaga?.posicao, 2);
    });

    test('tirar da fila atualiza a lista da tela', () async {
      await provider.carregar();
      final primeiro = provider.fila.first;

      await provider.removerDaFila(primeiro);

      expect(provider.fila, hasLength(2));
      expect(provider.fila.any((i) => i.id == primeiro.id), isFalse);
      expect(provider.fila.first.posicao, 1);
    });

    test('sem ninguém aguardando, não há próximo a receber vaga', () async {
      for (var i = 0; i < 3; i++) {
        await filas.oferecerVagaAoPrimeiro(psicoIndividual);
      }

      await provider.carregar();

      expect(provider.fila, hasLength(3));
      expect(provider.proximoAReceberVaga, isNull);
    });

    test('falha de rede vira mensagem de erro para a tela', () async {
      MockDatabase.simularFalhaDeRede = true;

      await provider.carregar();

      expect(provider.erro, isNotNull);
      expect(provider.carregando, isFalse);
      expect(provider.servico, isNull);
    });
  });

  // Com o Supabase ligado, abrir e fechar horário acontece no banco real e
  // é copiado para o mock pelo `espelharStatusHorario`. A lista de espera
  // (que continua no mock) precisa enxergar essa mudança.
  group('Espelho dos horários (Supabase)', () {
    /// Ids dos horários livres do serviço, segundo o mock.
    Future<List<int>> idsLivres(int idOferta) async => [
      for (final h in await servicos.listarHorarios(idOferta))
        if (h.livre) h.id,
    ];

    test('copia o novo status do horário para o mock', () async {
      final id = (await idsLivres(psicoIndividual)).first;

      db.espelharStatusHorario(id, StatusServicoHorario.cancelado);
      expect(db.servicoHorario(id).status, StatusServicoHorario.cancelado);

      db.espelharStatusHorario(id, StatusServicoHorario.disponivel);
      expect(db.servicoHorario(id).status, StatusServicoHorario.disponivel);
    });

    test('horário que não existe no mock é ignorado, sem erro', () {
      expect(
        () => db.espelharStatusHorario(-1, StatusServicoHorario.cancelado),
        returnsNormally,
      );
    });

    test('fechado no banco real: a fila não oferece vaga', () async {
      for (final id in await idsLivres(psicoIndividual)) {
        db.espelharStatusHorario(id, StatusServicoHorario.cancelado);
      }

      await expectLater(
        filas.oferecerVagaAoPrimeiro(psicoIndividual),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('reaberto no banco real: a fila volta a oferecer vaga', () async {
      final livres = await idsLivres(psicoIndividual);
      for (final id in livres) {
        db.espelharStatusHorario(id, StatusServicoHorario.cancelado);
      }

      db.espelharStatusHorario(livres.first, StatusServicoHorario.disponivel);
      await filas.oferecerVagaAoPrimeiro(psicoIndividual);

      final fila = await filas.listarDoServico(psicoIndividual);
      expect(fila.first.entrada.status, StatusListaEspera.vagaOfertada);
    });
  });
}
