import 'package:flutter_test/flutter_test.dart';
import 'package:locus_mobile/models/agendamento.dart';

// O Supabase manda data_solicitacao em UTC (timestamptz). O app tem que
// mostrar na hora do celular.

void main() {
  Map<String, dynamic> json(String dataSolicitacao) => {
    'id_agendamento': 1,
    'id_usuario': 2,
    'id_servico_horario': 3,
    'status': 'agendado',
    'data_solicitacao': dataSolicitacao,
  };

  test('data do pedido vinda do Supabase (UTC) vira hora do celular', () {
    final a = Agendamento.fromJson(json('2026-12-01T01:30:00+00:00'));
    expect(a.dataSolicitacao.isUtc, isFalse);
    expect(a.dataSolicitacao, DateTime.utc(2026, 12, 1, 1, 30).toLocal());
  });

  test('cópia offline (hora local, sem fuso) continua igual', () {
    final original = DateTime(2026, 11, 30, 22, 30);
    final a = Agendamento.fromJson(json(original.toIso8601String()));
    expect(a.dataSolicitacao, original);
    expect(Agendamento.fromJson(a.toJson()).dataSolicitacao, original);
  });
}
