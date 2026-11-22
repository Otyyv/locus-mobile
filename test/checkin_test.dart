import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/agendamento.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/models/horario_disponivel.dart';
import 'package:locus_mobile/models/servico_horario.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_checkin_repository.dart';
import 'package:locus_mobile/repositories/mock/mock_servico_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';
import 'package:locus_mobile/utils/checkin_qr.dart';
import 'package:locus_mobile/utils/regras_negocio.dart';

// Testes do check-in por QR Code (passo 1 da proposta em
// docs/propostas/checkin-qrcode.md): regras, QR, campos novos e o mock.
// Rode só este arquivo com: flutter test test/checkin_test.dart

const joao = 2;
const psicoIndividual = 11; // serviço da Carla
const manicure = 15;

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    Intl.defaultLocale = 'pt_BR';
    MockDatabase.atraso = Duration.zero; // testes sem espera
  });

  group('RegrasNegocio.podeFazerCheckin', () {
    final inicio = DateTime(2026, 11, 23, 10);
    const agendado = StatusAgendamento.agendado;

    test('abre 1 hora antes do início', () {
      final abertura = inicio.subtract(const Duration(hours: 1));
      expect(
        RegrasNegocio.podeFazerCheckin(agendado, inicio, abertura),
        isTrue,
      );
      expect(
        RegrasNegocio.podeFazerCheckin(
          agendado,
          inicio,
          abertura.subtract(const Duration(minutes: 1)),
        ),
        isFalse,
      );
    });

    test('fecha 30 minutos depois do início', () {
      final fechamento = inicio.add(const Duration(minutes: 30));
      expect(
        RegrasNegocio.podeFazerCheckin(agendado, inicio, fechamento),
        isTrue,
      );
      expect(
        RegrasNegocio.podeFazerCheckin(
          agendado,
          inicio,
          fechamento.add(const Duration(minutes: 1)),
        ),
        isFalse,
      );
    });

    test('só para atendimento ativo (agendado ou confirmado)', () {
      for (final status in StatusAgendamento.values) {
        expect(
          RegrasNegocio.podeFazerCheckin(status, inicio, inicio),
          status.isAtivo,
          reason: status.name,
        );
      }
    });
  });

  group('CheckinQr', () {
    final agendamento = Agendamento(
      id: 123,
      idUsuario: 1,
      idServicoHorario: 1,
      status: StatusAgendamento.agendado,
      dataSolicitacao: DateTime(2026, 11, 20),
      codigoCheckin: 'ABCD2345',
    );

    test('monta o texto do QR e lê de volta', () {
      final texto = CheckinQr.conteudo(agendamento);
      expect(texto, 'locus:checkin:123:ABCD2345');

      final leitura = CheckinQr.ler(texto)!;
      expect(leitura.idAgendamento, 123);
      expect(leitura.codigo, 'ABCD2345');
    });

    test('aceita espaços em volta (alguns leitores colocam)', () {
      expect(CheckinQr.ler('  locus:checkin:123:ABCD2345\n'), isNotNull);
    });

    test('recusa QR que não é de check-in do Locus', () {
      for (final texto in [
        '',
        'https://www.unit.br',
        'locus:checkin:',
        'locus:checkin:123',
        'locus:checkin:abc:ABCD2345', // id não é número
        'locus:checkin:0:ABCD2345', // id inválido
        'locus:checkin:123:ABCD234', // código curto
        'locus:checkin:123:abcd2345', // minúsculas
        'locus:checkin:123:ABCD2340', // "0" não existe no alfabeto
        'locus:checkin:123:ABCD2345:extra',
        'outro:checkin:123:ABCD2345',
      ]) {
        expect(CheckinQr.ler(texto), isNull, reason: texto);
      }
    });

    test('agendamento sem código não gera QR', () {
      final semCodigo = Agendamento(
        id: 1,
        idUsuario: 1,
        idServicoHorario: 1,
        status: StatusAgendamento.agendado,
        dataSolicitacao: DateTime(2026, 11, 20),
      );
      expect(() => CheckinQr.conteudo(semCodigo), throwsStateError);
    });

    test('código novo: 8 caracteres válidos e diferentes a cada vez', () {
      final codigos = {for (var i = 0; i < 50; i++) CheckinQr.novoCodigo()};
      expect(codigos, hasLength(50));
      for (final c in codigos) {
        expect(CheckinQr.ler('locus:checkin:1:$c'), isNotNull, reason: c);
      }
      // Com a mesma "semente", o sorteio se repete (útil em testes).
      expect(CheckinQr.novoCodigo(Random(7)), CheckinQr.novoCodigo(Random(7)));
    });
  });

  group('Agendamento (campos do check-in)', () {
    final chegou = DateTime(2026, 11, 23, 9, 52);
    final agendamento = Agendamento(
      id: 1,
      idUsuario: 1,
      idServicoHorario: 1,
      status: StatusAgendamento.confirmado,
      dataSolicitacao: DateTime(2026, 11, 20),
      codigoCheckin: 'ABCD2345',
      dataCheckin: chegou,
    );

    test('vai e volta pelo JSON (cópia offline)', () {
      final volta = Agendamento.fromJson(agendamento.toJson());
      expect(volta.codigoCheckin, 'ABCD2345');
      expect(volta.dataCheckin, chegou);
      expect(volta.fezCheckin, isTrue);
    });

    test('JSON antigo, sem os campos novos, ainda funciona', () {
      final antigo = agendamento.toJson()
        ..remove('codigo_checkin')
        ..remove('data_checkin');
      final volta = Agendamento.fromJson(antigo);
      expect(volta.codigoCheckin, isNull);
      expect(volta.dataCheckin, isNull);
      expect(volta.fezCheckin, isFalse);
    });

    test('mudar o status não apaga o check-in', () {
      final realizado = agendamento.copyWith(
        status: StatusAgendamento.realizado,
      );
      expect(realizado.codigoCheckin, 'ABCD2345');
      expect(realizado.dataCheckin, chegou);
    });
  });

  group('Códigos nos dados de exemplo e ao agendar', () {
    test('todo agendamento de exemplo tem um código só dele', () {
      final db = criarDadosDeExemplo();
      final codigos = db.agendamentos.map((a) => a.codigoCheckin).toList();
      expect(codigos, everyElement(isNotNull));
      expect(codigos.toSet(), hasLength(codigos.length));
    });

    test('agendar pelo app cria o código', () async {
      final db = criarDadosDeExemplo();
      final livre = (await MockServicoRepository(db).listarHorarios(manicure))
          .firstWhere((h) => h.livre);

      final novo = await MockAgendamentoRepository(db)
          .agendar(idUsuario: joao, idServicoHorario: livre.id);

      expect(CheckinQr.ler(CheckinQr.conteudo(novo)), isNotNull);
    });
  });

  group('MockCheckinRepository', () {
    late MockDatabase db;
    late DateTime agora;
    late MockCheckinRepository checkin;
    late Agendamento alvo;

    setUp(() {
      db = criarDadosDeExemplo();
      // Relógio fixo, sem segundos (os horários só têm hora e minuto).
      final n = DateTime.now();
      agora = DateTime(n.year, n.month, n.day, n.hour, n.minute);
      checkin = MockCheckinRepository(db, relogio: () => agora);
      alvo = db.agendamentos.firstWhere(
        (a) => a.status.isAtivo && db.ofertaDoAgendamento(a) == psicoIndividual,
      );
    });

    /// Muda o horário do [alvo] para começar em `agora + diferenca`.
    void comecarDaquiA(Duration diferenca) {
      final inicio = agora.add(diferenca);
      String hora(DateTime d) =>
          '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}';
      final novoHorario = HorarioDisponivel(
        id: db.novoId(),
        data: DateTime(inicio.year, inicio.month, inicio.day),
        horaInicio: hora(inicio),
        horaFim: hora(inicio.add(const Duration(hours: 1))),
      );
      db.horarios.add(novoHorario);
      final sh = db.servicoHorario(alvo.idServicoHorario);
      db.atualizarServicoHorario(
        ServicoHorario(
          id: sh.id,
          idInstituicaoServico: sh.idInstituicaoServico,
          idHorario: novoHorario.id,
          idProfissional: sh.idProfissional,
          status: sh.status,
        ),
      );
    }

    String qrDoAlvo() => CheckinQr.conteudo(alvo);

    Future<void> registrar(String qr, {int servico = psicoIndividual}) =>
        checkin.registrar(idInstituicaoServico: servico, conteudoQr: qr);

    /// Confere que [acao] falha com uma mensagem que contém [trecho].
    Future<void> deveRecusar(Future<void> acao, String trecho) => expectLater(
      acao,
      throwsA(
        isA<RepositoryException>().having(
          (e) => e.mensagem,
          'mensagem',
          contains(trecho),
        ),
      ),
    );

    test('dentro da janela: grava a hora e avisa o paciente', () async {
      comecarDaquiA(const Duration(minutes: 20));
      final avisosAntes = db.avisos.length;

      final resultado = await checkin.registrar(
        idInstituicaoServico: psicoIndividual,
        conteudoQr: qrDoAlvo(),
      );

      expect(resultado.jaTinhaFeito, isFalse);
      expect(resultado.atendimento.agendamento.dataCheckin, agora);
      expect(db.agendamento(alvo.id).dataCheckin, agora);
      final novos = db.avisos.skip(avisosAntes);
      expect(
        novos.where(
          (a) =>
              a.idUsuario == alvo.idUsuario && a.tipo == TipoAviso.atendimento,
        ),
        hasLength(1),
      );
    });

    test('ler o mesmo QR de novo mostra a hora da primeira vez', () async {
      comecarDaquiA(const Duration(minutes: 20));
      final primeira = agora;
      await registrar(qrDoAlvo());

      agora = agora.add(const Duration(minutes: 5));
      final segunda = await checkin.registrar(
        idInstituicaoServico: psicoIndividual,
        conteudoQr: qrDoAlvo(),
      );

      expect(segunda.jaTinhaFeito, isTrue);
      expect(segunda.atendimento.agendamento.dataCheckin, primeira);
    });

    test('marcar realizado depois não apaga a hora do check-in', () async {
      comecarDaquiA(const Duration(minutes: -10)); // já começou
      await registrar(qrDoAlvo());

      await MockAgendamentoRepository(db).marcarRealizado(alvo.id);

      final depois = db.agendamento(alvo.id);
      expect(depois.status, StatusAgendamento.realizado);
      expect(depois.dataCheckin, agora);
    });

    test('QR que não é do Locus é recusado', () async {
      await deveRecusar(registrar('https://www.unit.br'), 'QR Code inválido');
    });

    test('código errado é recusado (mesma mensagem)', () async {
      comecarDaquiA(const Duration(minutes: 20));
      final outroCodigo = alvo.codigoCheckin == 'ABCD2345'
          ? 'WXYZ6789'
          : 'ABCD2345';

      await deveRecusar(
        registrar('locus:checkin:${alvo.id}:$outroCodigo'),
        'QR Code inválido',
      );
      expect(db.agendamento(alvo.id).fezCheckin, isFalse);
    });

    test('agendamento que não existe é recusado (mesma mensagem)', () async {
      await deveRecusar(
        registrar('locus:checkin:999999999:ABCD2345'),
        'QR Code inválido',
      );
    });

    test('QR de outro serviço é recusado', () async {
      comecarDaquiA(const Duration(minutes: 20));
      final nomeServico = db.montarAgendamento(alvo).servico.nome;

      await deveRecusar(registrar(qrDoAlvo(), servico: manicure), nomeServico);
      expect(db.agendamento(alvo.id).fezCheckin, isFalse);
    });

    test('cedo demais: diz a que horas o check-in abre', () async {
      comecarDaquiA(const Duration(hours: 3));

      await deveRecusar(registrar(qrDoAlvo()), 'O check-in abre às');
      expect(db.agendamento(alvo.id).fezCheckin, isFalse);
    });

    test('tarde demais: o prazo já passou', () async {
      comecarDaquiA(const Duration(hours: -2));

      await deveRecusar(registrar(qrDoAlvo()), 'já passou');
    });

    test('atendimento cancelado não faz check-in', () async {
      comecarDaquiA(const Duration(minutes: 20));
      db.atualizarAgendamento(
        alvo.copyWith(status: StatusAgendamento.cancelado),
      );

      await deveRecusar(registrar(qrDoAlvo()), 'Cancelado');
    });
  });
}
