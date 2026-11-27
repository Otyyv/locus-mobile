import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:locus_mobile/repositories/supabase/supabase_checkin_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Teste de INTEGRAÇÃO do check-in com o Supabase de verdade.
//
// Só roda se existir o supabase.json na raiz do projeto (o mesmo do
// `flutter run --dart-define-from-file=supabase.json`). Sem ele, é pulado.
//
// Ele só LÊ o banco e testa os casos de erro: não muda nenhum dado.
// O caminho de sucesso (gravar o check-in) é testado no celular, pelo
// roteiro do supabase/LEIA-ME.md.

void main() {
  final arquivo = File('supabase.json');
  final pular = arquivo.existsSync()
      ? false
      : 'sem supabase.json: teste com o banco de verdade pulado';

  late SupabaseClient cliente;

  setUpAll(() {
    if (!arquivo.existsSync()) return;
    final config = jsonDecode(arquivo.readAsStringSync()) as Map;
    cliente = SupabaseClient(
      config['SUPABASE_URL'] as String,
      config['SUPABASE_KEY'] as String,
    );
  });

  /// Um agendamento ativo que começa daqui a mais de 2 horas (fora da
  /// janela do check-in), com o serviço e o código dele.
  Future<Map<String, dynamic>> agendamentoLonge() async {
    final linhas = await cliente
        .from('agendamento')
        .select(
          'id_agendamento, codigo_checkin, '
          'servico_horario!inner(id_instituicao_servico, '
          'horario_disponivel(data, hora_inicio))',
        )
        .inFilter('status', ['agendado', 'confirmado']);
    final limite = DateTime.now().add(const Duration(hours: 2));
    return linhas.firstWhere((l) {
      final h = (l['servico_horario'] as Map)['horario_disponivel'] as Map;
      final inicio = DateTime.parse('${h['data']}T${h['hora_inicio']}');
      return inicio.isAfter(limite);
    });
  }

  int servicoDe(Map<String, dynamic> linha) =>
      (linha['servico_horario'] as Map)['id_instituicao_servico'] as int;

  /// Chama o fazer_checkin e devolve a mensagem de erro do banco.
  Future<String> erroDoBanco(
    int servico,
    int agendamento,
    String codigo,
  ) async {
    try {
      await cliente.rpc(
        'fazer_checkin',
        params: {
          'p_id_instituicao_servico': servico,
          'p_id_agendamento': agendamento,
          'p_codigo': codigo,
        },
      );
    } on PostgrestException catch (e) {
      return e.message;
    }
    fail('o banco deveria ter recusado o check-in');
  }

  test('todo agendamento tem código de check-in', () async {
    final semCodigo = await cliente
        .from('agendamento')
        .select('id_agendamento')
        .isFilter('codigo_checkin', null);
    expect(semCodigo, isEmpty);
  }, skip: pular);

  test('código errado: QR Code inválido', () async {
    final a = await agendamentoLonge();
    final errado = a['codigo_checkin'] == 'ABCD2345' ? 'WXYZ6789' : 'ABCD2345';

    final erro = await erroDoBanco(
      servicoDe(a),
      a['id_agendamento'] as int,
      errado,
    );

    expect(erro, SupabaseCheckinRepository.qrInvalido);
  }, skip: pular);

  test('agendamento que não existe: a mesma mensagem', () async {
    final erro = await erroDoBanco(13, 999999999, 'ABCD2345');
    expect(erro, SupabaseCheckinRepository.qrInvalido);
  }, skip: pular);

  test('QR de outro serviço: diz de qual serviço é', () async {
    final a = await agendamentoLonge();
    final outroServico = servicoDe(a) == 13 ? 11 : 13;

    final erro = await erroDoBanco(
      outroServico,
      a['id_agendamento'] as int,
      a['codigo_checkin'] as String,
    );

    expect(erro, contains('não do seu serviço.'));
  }, skip: pular);

  test('cedo demais: diz a que horas o check-in abre', () async {
    final a = await agendamentoLonge();

    final erro = await erroDoBanco(
      servicoDe(a),
      a['id_agendamento'] as int,
      a['codigo_checkin'] as String,
    );

    expect(erro, startsWith('O check-in abre às '));
  }, skip: pular);
}
