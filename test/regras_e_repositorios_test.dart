import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_auth_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_lista_espera_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_servico_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';
import 'package:locus_mobile/utils/regras_negocio.dart';

// Testes automáticos: rode com `flutter test`.

const maria = 1;
const joao = 2;
const psicoIndividual = 11; // esgotado, com fila
const limpezaPele = 16; // esgotado, Maria na fila
const manicure = 15;

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    MockDatabase.atraso = Duration.zero; // testes sem espera
  });

  group('RegrasNegocio (prazos)', () {
    final inicio = DateTime(2026, 10, 20, 14);
    const agendado = StatusAgendamento.agendado;

    test('cancelar: só até 24h antes', () {
      expect(
        RegrasNegocio.podeCancelar(
          agendado,
          inicio,
          inicio.subtract(const Duration(hours: 25)),
        ),
        isTrue,
      );
      expect(
        RegrasNegocio.podeCancelar(
          agendado,
          inicio,
          inicio.subtract(const Duration(hours: 23)),
        ),
        isFalse,
      );
      expect(
        RegrasNegocio.podeCancelar(
          StatusAgendamento.realizado,
          inicio,
          inicio.subtract(const Duration(days: 5)),
        ),
        isFalse,
      );
    });

    test('confirmar presença: a partir de 48h antes e antes do início', () {
      expect(
        RegrasNegocio.podeConfirmarPresenca(
          agendado,
          inicio,
          inicio.subtract(const Duration(hours: 49)),
        ),
        isFalse,
      );
      expect(
        RegrasNegocio.podeConfirmarPresenca(
          agendado,
          inicio,
          inicio.subtract(const Duration(hours: 47)),
        ),
        isTrue,
      );
      expect(
        RegrasNegocio.podeConfirmarPresenca(
          agendado,
          inicio,
          inicio.add(const Duration(minutes: 1)),
        ),
        isFalse,
      );
    });

    test('registrar realizado/falta: só depois do início', () {
      expect(
        RegrasNegocio.podeRegistrarAtendimento(
          agendado,
          inicio,
          inicio.subtract(const Duration(minutes: 1)),
        ),
        isFalse,
      );
      expect(
        RegrasNegocio.podeRegistrarAtendimento(
          StatusAgendamento.confirmado,
          inicio,
          inicio,
        ),
        isTrue,
      );
    });
  });

  group('Repositórios mock', () {
    late MockDatabase db;
    late MockServicoRepository servicos;
    late MockAgendamentoRepository agendamentos;
    late MockListaEsperaRepository filas;

    setUp(() {
      db = criarDadosDeExemplo();
      servicos = MockServicoRepository(db);
      agendamentos = MockAgendamentoRepository(db);
      filas = MockListaEsperaRepository(db);
    });

    /// Primeiro horário livre do serviço com início depois de `apos`.
    Future<int> horarioLivre(int idOferta, Duration apos) async {
      final lista = await servicos.listarHorarios(idOferta);
      final limite = DateTime.now().add(apos);
      return lista.firstWhere((h) => h.livre && h.inicio.isAfter(limite)).id;
    }

    test('login de demonstração funciona e senha errada falha', () async {
      final auth = MockAuthRepository(db);
      final u = await auth.login(email: 'maria@exemplo.com', senha: '123456');
      expect(u.id, maria);
      expect(
        () => auth.login(email: 'maria@exemplo.com', senha: 'errada'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('dados de exemplo: serviços esgotados com fila', () async {
      final psico = await servicos.buscarServico(psicoIndividual);
      expect(psico.temVagaLivre, isFalse);
      expect(psico.pessoasNaFila, 3);

      final filasMaria = await filas.listarDoPaciente(maria);
      final naLimpeza = filasMaria.firstWhere(
        (i) => i.entrada.idInstituicaoServico == limpezaPele,
      );
      expect(naLimpeza.posicao, 2);
    });

    test(
      'agendar reserva o horário e só permite 1 ativo por serviço',
      () async {
        final idHorario = await horarioLivre(manicure, const Duration(days: 2));
        await agendamentos.agendar(
          idUsuario: joao,
          idServicoHorario: idHorario,
        );
        expect(
          db.servicoHorario(idHorario).status,
          StatusServicoHorario.reservado,
        );

        final outro = await horarioLivre(manicure, const Duration(days: 3));
        expect(
          () => agendamentos.agendar(idUsuario: joao, idServicoHorario: outro),
          throwsA(isA<RepositoryException>()),
        );
      },
    );

    test(
      'serviço esgotado: não agenda, mas entra na fila (só uma vez)',
      () async {
        final idHorario = await horarioLivre(psicoIndividual, Duration.zero);
        expect(
          () => agendamentos.agendar(
            idUsuario: joao,
            idServicoHorario: idHorario,
          ),
          throwsA(isA<RepositoryException>()),
        );

        await filas.entrar(
          idUsuario: joao,
          idInstituicaoServico: psicoIndividual,
        );
        final itens = await filas.listarDoPaciente(joao);
        expect(itens.single.posicao, 4);

        expect(
          () => filas.entrar(
            idUsuario: joao,
            idInstituicaoServico: psicoIndividual,
          ),
          throwsA(isA<RepositoryException>()),
        );
      },
    );

    test('cancelar libera o horário e oferece a vaga ao 1º da fila', () async {
      // Um agendamento futuro (> 24h) da psicoterapia individual.
      final futuro = db.agendamentos
          .map(db.montarAgendamento)
          .firstWhere(
            (d) =>
                d.oferta.id == psicoIndividual &&
                d.status.isAtivo &&
                d.inicio.isAfter(DateTime.now().add(const Duration(days: 2))),
          );

      await agendamentos.cancelar(futuro.id);
      expect(
        db.servicoHorario(futuro.agendamento.idServicoHorario).status,
        StatusServicoHorario.disponivel,
      );

      final fila = await filas.listarDoServico(psicoIndividual);
      expect(fila.first.entrada.status, StatusListaEspera.vagaOfertada);
      final primeiro = fila.first.paciente.id;
      expect(
        db.avisos.any(
          (a) => a.idUsuario == primeiro && a.tipo == TipoAviso.vagaLiberada,
        ),
        isTrue,
      );

      // O 1º da fila agora consegue agendar, mesmo com o serviço esgotado.
      final idHorario = await horarioLivre(psicoIndividual, Duration.zero);
      await agendamentos.agendar(
        idUsuario: primeiro,
        idServicoHorario: idHorario,
      );
      expect(db.entradaFila(fila.first.id).status, StatusListaEspera.atendido);
    });

    test('prestador oferece vaga ao 1º da fila (que recebe aviso)', () async {
      await filas.oferecerVagaAoPrimeiro(psicoIndividual);
      final fila = await filas.listarDoServico(psicoIndividual);
      expect(fila.first.entrada.status, StatusListaEspera.vagaOfertada);
      expect(fila[1].entrada.status, StatusListaEspera.aguardando);
      expect(
        db.avisos.any(
          (a) =>
              a.idUsuario == fila.first.paciente.id &&
              a.tipo == TipoAviso.vagaLiberada,
        ),
        isTrue,
      );
    });

    test(
      'horário reservado não pode ser fechado; livre abre e fecha',
      () async {
        final horarios = await servicos.listarHorarios(manicure);
        final reservado = horarios.firstWhere(
          (h) => h.status == StatusServicoHorario.reservado,
        );
        expect(
          () => servicos.fecharHorario(reservado.id),
          throwsA(isA<RepositoryException>()),
        );

        final livre = horarios.firstWhere((h) => h.livre);
        await servicos.fecharHorario(livre.id);
        expect(
          db.servicoHorario(livre.id).status,
          StatusServicoHorario.cancelado,
        );
        await servicos.abrirHorario(livre.id);
        expect(
          db.servicoHorario(livre.id).status,
          StatusServicoHorario.disponivel,
        );
      },
    );

    test('prestador marca falta só depois do horário', () async {
      final detalhes = db.agendamentos.map(db.montarAgendamento).toList();
      final passado = detalhes.firstWhere(
        (d) => d.status.isAtivo && d.inicio.isBefore(DateTime.now()),
      );
      final futuro = detalhes.firstWhere(
        (d) => d.status.isAtivo && d.inicio.isAfter(DateTime.now()),
      );

      await agendamentos.marcarFalta(passado.id);
      expect(db.agendamento(passado.id).status, StatusAgendamento.falta);

      expect(
        () => agendamentos.marcarRealizado(futuro.id),
        throwsA(isA<RepositoryException>()),
      );
    });
  });
}
