import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/agendamento.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/repositories/mock/mock_checkin_repository.dart';
import 'package:locus_mobile/utils/checkin_qr.dart';
import 'package:locus_mobile/utils/regras_negocio.dart';

// Testes do modo demonstração do check-in (--dart-define=DEMO_CHECKIN=true).
// Rode só este arquivo com: flutter test test/demo_checkin_test.dart

const joao = 2;
const lucas = 4; // usuário do prestador de Fisioterapia ortopédica
const fisioOrtopedica = 13;

void main() {
  // O dia da apresentação, às 10h: dados sempre iguais.
  final segunda10h = DateTime(2026, 11, 30, 10);

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    MockDatabase.atraso = Duration.zero;
  });

  /// Atendimentos ativos do João na Fisioterapia ortopédica.
  List<Agendamento> doJoaoNaFisio(MockDatabase db) => db.agendamentos
      .where(
        (a) =>
            a.idUsuario == joao &&
            a.status.isAtivo &&
            db.ofertaDoAgendamento(a) == fisioOrtopedica,
      )
      .toList();

  test('sem a opção, o atendimento do João fica para daqui a dias', () {
    final db = criarDadosDeExemplo(agora: segunda10h);

    final atendimento = db.montarAgendamento(doJoaoNaFisio(db).single);

    expect(
      atendimento.inicio.isAfter(segunda10h.add(const Duration(days: 3))),
      isTrue,
    );
  });

  test('com a opção, começa daqui a 15 minutos, com o Lucas', () {
    final db = criarDadosDeExemplo(agora: segunda10h, demoCheckin: true);

    final atendimento = db.montarAgendamento(doJoaoNaFisio(db).single);

    expect(
      atendimento.inicio,
      segunda10h.add(const Duration(minutes: minutosDemoCheckin)),
    );
    expect(atendimento.profissional?.idUsuario, lucas);
    expect(
      RegrasNegocio.podeFazerCheckin(
        atendimento.status,
        atendimento.inicio,
        segunda10h,
      ),
      isTrue,
    );
  });

  test('continua 1 atendimento ativo e as vagas não mudam', () {
    final normal = criarDadosDeExemplo(agora: segunda10h);
    final demo = criarDadosDeExemplo(agora: segunda10h, demoCheckin: true);

    expect(doJoaoNaFisio(demo), hasLength(1));
    expect(
      demo.vagasOcupadas(fisioOrtopedica),
      normal.vagasOcupadas(fisioOrtopedica),
    );
  });

  test('o horário antigo do João volta a ficar livre', () {
    final normal = criarDadosDeExemplo(agora: segunda10h);
    final demo = criarDadosDeExemplo(agora: segunda10h, demoCheckin: true);

    // Os dados são gerados sempre na mesma ordem: os ids batem.
    final horarioAntigo = doJoaoNaFisio(normal).single.idServicoHorario;

    expect(
      demo.servicoHorario(horarioAntigo).status,
      StatusServicoHorario.disponivel,
    );
  });

  test('o aviso do João já mostra o horário novo', () {
    final db = criarDadosDeExemplo(agora: segunda10h, demoCheckin: true);

    final avisosDoJoao = db.avisos
        .where((a) => a.idUsuario == joao)
        .map((a) => a.mensagem);

    expect(avisosDoJoao, contains(contains('30/11 às 10:15')));
  });

  test('o Lucas consegue fazer o check-in do João', () async {
    final db = criarDadosDeExemplo(agora: segunda10h, demoCheckin: true);
    final checkin = MockCheckinRepository(db, relogio: () => segunda10h);
    final qr = CheckinQr.conteudo(doJoaoNaFisio(db).single);

    final resultado = await checkin.registrar(
      idInstituicaoServico: fisioOrtopedica,
      conteudoQr: qr,
    );

    expect(resultado.jaTinhaFeito, isFalse);
    expect(resultado.atendimento.paciente.id, joao);
  });

  test('funciona até perto da meia-noite (o atendimento vira o dia)', () async {
    final domingo2355 = DateTime(2026, 11, 29, 23, 55);
    final db = criarDadosDeExemplo(agora: domingo2355, demoCheckin: true);
    final checkin = MockCheckinRepository(db, relogio: () => domingo2355);

    final atendimento = doJoaoNaFisio(db).single;
    expect(
      db.montarAgendamento(atendimento).inicio,
      DateTime(2026, 11, 30, 0, 10),
    );
    await checkin.registrar(
      idInstituicaoServico: fisioOrtopedica,
      conteudoQr: CheckinQr.conteudo(atendimento),
    );
    expect(db.agendamento(atendimento.id).fezCheckin, isTrue);
  });
}
