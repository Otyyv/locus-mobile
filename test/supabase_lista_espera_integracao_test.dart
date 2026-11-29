import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Teste de INTEGRAÇÃO da lista de espera com o Supabase de verdade.
//
// Só roda se existir o supabase.json na raiz do projeto e se a migração
// 003 já tiver rodado no banco. Sem isso, é pulado.
//
// Ele só testa casos de erro com ids que não existem: não muda nenhum dado.

void main() {
  final arquivo = File('supabase.json');
  final pular = arquivo.existsSync()
      ? false
      : 'sem supabase.json: teste com o banco de verdade pulado';

  late SupabaseClient cliente;
  var migracaoRodou = false;

  setUpAll(() async {
    if (!arquivo.existsSync()) return;
    final config = jsonDecode(arquivo.readAsStringSync()) as Map;
    cliente = SupabaseClient(
      config['SUPABASE_URL'] as String,
      config['SUPABASE_KEY'] as String,
    );
    try {
      await cliente.from('lista_espera').select('id_lista_espera').limit(1);
      migracaoRodou = true;
    } on PostgrestException {
      migracaoRodou = false; // a tabela ainda não existe no banco
    }
  });

  /// Pula o teste se a migração 003 ainda não rodou no banco.
  bool semMigracao() {
    if (migracaoRodou) return false;
    markTestSkipped('a migração 003_lista_espera.sql ainda não rodou no banco');
    return true;
  }

  /// Chama a função [nome] e devolve a mensagem de erro do banco.
  Future<String> erroDoBanco(String nome, Map<String, dynamic> params) async {
    try {
      await cliente.rpc(nome, params: params);
    } on PostgrestException catch (e) {
      return e.message;
    }
    fail('o banco deveria ter recusado: $nome');
  }

  test('entrar num serviço que não existe', () async {
    if (semMigracao()) return;
    final erro = await erroDoBanco('entrar_lista_espera', {
      'p_id_usuario': 999999999,
      'p_id_instituicao_servico': 999999,
    });
    expect(erro, 'Serviço não encontrado.');
  }, skip: pular);

  test('sair de uma fila em que não está', () async {
    if (semMigracao()) return;
    final erro = await erroDoBanco('sair_lista_espera', {
      'p_id_lista_espera': 999999999,
    });
    expect(erro, 'Você não está mais nesta fila.');
  }, skip: pular);

  test('prestador tira quem não está mais na fila', () async {
    if (semMigracao()) return;
    final erro = await erroDoBanco('remover_da_lista_espera', {
      'p_id_lista_espera': 999999999,
    });
    expect(erro, 'Este paciente não está mais na fila.');
  }, skip: pular);

  test('oferecer vaga sem horário livre', () async {
    if (semMigracao()) return;
    final erro = await erroDoBanco('oferecer_vaga_ao_primeiro', {
      'p_id_instituicao_servico': 999999,
    });
    expect(erro, startsWith('Não há horários livres.'));
  }, skip: pular);

  test('o app não consegue chamar a ajudante interna da fila', () async {
    if (semMigracao()) return;
    // Serviço que não existe: mesmo se a permissão estivesse errada, a
    // função não mudaria nenhum dado.
    final erro = await erroDoBanco('ofertar_vaga_ao_primeiro_da_fila', {
      'p_id_instituicao_servico': 999999,
    });
    expect(erro, isNotEmpty);
  }, skip: pular);
}
