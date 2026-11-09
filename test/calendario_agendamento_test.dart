import 'package:flutter_test/flutter_test.dart';
import 'package:locus_mobile/utils/calendario_agendamento.dart';

void main() {
  final inicio = DateTime(2026, 11, 16, 8);

  group('montarEventoAgendamento', () {
    test('usa título discreto, sem o nome do serviço', () {
      final e = montarEventoAgendamento(
        servico: 'Psicoterapia individual',
        instituicao: 'Núcleo de Psicologia',
        inicio: inicio,
      );
      expect(e.title, tituloEventoAgendamento);
      expect(e.title, isNot(contains('Psicoterapia')));
    });

    test('coloca serviço e local na descrição', () {
      final e = montarEventoAgendamento(
        servico: 'Limpeza dental',
        instituicao: 'Clínica-Escola de Odontologia',
        inicio: inicio,
      );
      expect(e.description, contains('Serviço: Limpeza dental'));
      expect(e.description, contains('Local: Clínica-Escola de Odontologia'));
    });

    test('inclui o profissional só quando informado', () {
      final com = montarEventoAgendamento(
        servico: 'S', instituicao: 'I', inicio: inicio,
        profissional: 'Ricardo Barros',
      );
      final sem = montarEventoAgendamento(
        servico: 'S', instituicao: 'I', inicio: inicio, profissional: '  ',
      );
      expect(com.description, contains('Profissional: Ricardo Barros'));
      expect(sem.description, isNot(contains('Profissional')));
    });

    test('junta instituição e endereço no local', () {
      final e = montarEventoAgendamento(
        servico: 'S', instituicao: 'Núcleo de Psicologia', inicio: inicio,
        endereco: 'Campus UNIT, Recife - PE',
      );
      expect(e.location, 'Núcleo de Psicologia – Campus UNIT, Recife - PE');
    });

    test('sem endereço, o local é só a instituição', () {
      final e = montarEventoAgendamento(
        servico: 'S', instituicao: 'Núcleo de Psicologia', inicio: inicio,
      );
      expect(e.location, 'Núcleo de Psicologia');
    });

    test('sem hora de fim, dura 1 hora', () {
      final e = montarEventoAgendamento(
        servico: 'S', instituicao: 'I', inicio: inicio,
      );
      expect(e.startDate, inicio);
      expect(e.endDate, inicio.add(const Duration(hours: 1)));
    });

    test('respeita a hora de fim informada', () {
      final fim = DateTime(2026, 11, 16, 8, 50);
      final e = montarEventoAgendamento(
        servico: 'S', instituicao: 'I', inicio: inicio, fim: fim,
      );
      expect(e.endDate, fim);
    });
  });
}
