import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/data/mock_database.dart';
import 'package:locus_mobile/models/enums.dart';
import 'package:locus_mobile/repositories/supabase/supabase_lista_espera_repository.dart';

// Lista de espera no Supabase (Parte 4, Fase 2).
//
// Estes testes NÃO acessam o banco. São "testes de contrato": leem o
// supabase/schema.sql e a migração 003 e conferem se o banco e o app falam
// a mesma língua (mesmos status, mesmas mensagens, mesmas permissões).
// O teste no banco de verdade está em supabase_lista_espera_integracao_test.

void main() {
  late String schema;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR'); // datas dos dados de exemplo
    schema = File('supabase/schema.sql').readAsStringSync().replaceAll('\r\n', '\n');
  });

  /// Trecho de [texto] entre `create or replace function <nome>(` e o fim
  /// da função (`end $$;`).
  String funcao(String texto, String nome) {
    final inicio = texto.indexOf('create or replace function $nome(');
    expect(inicio, isNot(-1), reason: 'função $nome');
    return texto.substring(inicio, texto.indexOf(r'end $$;', inicio));
  }

  const funcoesDoApp = {
    'entrar_lista_espera': 'int, int',
    'sair_lista_espera': 'bigint',
    'remover_da_lista_espera': 'bigint',
    'oferecer_vaga_ao_primeiro': 'int',
  };
  const ajudanteInterna = 'ofertar_vaga_ao_primeiro_da_fila';

  group('schema.sql x app', () {
    test('a tabela tem os mesmos status do app', () {
      final tabela = schema.substring(
        schema.indexOf('create table lista_espera'),
        schema.indexOf(');', schema.indexOf('create table lista_espera')),
      );
      final status = RegExp(r"status in \(([^)]*)\)").firstMatch(tabela)!.group(1)!;
      expect(
        status.split(',').map((s) => s.trim().replaceAll("'", '')).toList(),
        StatusListaEspera.values.map((s) => s.json).toList(),
      );
    });

    test('"na fila" é igual no banco e no app', () {
      expect(SupabaseListaEsperaRepository.statusNaFila, ['aguardando', 'vaga_ofertada']);
      expect(
        schema,
        contains("where status in ('aguardando','vaga_ofertada');"),
        reason: 'índice que impede entrar duas vezes',
      );
    });

    test('o app pode chamar as funções da fila, mas não a ajudante interna', () {
      funcoesDoApp.forEach((nome, parametros) {
        funcao(schema, nome);
        expect(
          schema,
          contains('grant execute on function $nome($parametros)'),
          reason: nome,
        );
      });
      funcao(schema, ajudanteInterna);
      expect(schema, isNot(contains('grant execute on function $ajudanteInterna')));
    });

    test('mesmas mensagens do MockListaEsperaRepository', () {
      final mock = File(
        'lib/repositories/mock/mock_lista_espera_repository.dart',
      ).readAsStringSync();
      for (final mensagem in [
        'Você já está na lista de espera deste serviço.',
        'Você já tem um agendamento ativo neste serviço.',
        'Este serviço tem vagas disponíveis. Escolha um horário.',
        'Você não está mais nesta fila.',
        'Este paciente não está mais na fila.',
        'Não há horários livres. Abra um horário antes de oferecer a vaga.',
        'Não há pacientes aguardando nesta lista.',
      ]) {
        expect(mock, contains(mensagem), reason: 'mock: $mensagem');
        expect(schema, contains(mensagem), reason: 'schema: $mensagem');
      }
    });

    test('agendar e cancelar usam a fila do banco', () {
      final agendar = funcao(schema, 'agendar');
      expect(agendar, contains('from lista_espera'));
      expect(agendar, contains("set status = 'atendido'"));

      final cancelar = funcao(schema, 'cancelar_agendamento');
      expect(cancelar, contains('returns int'));
      expect(cancelar, contains('return $ajudanteInterna('));
    });
  });

  group('migração 003', () {
    late String migracao;

    setUpAll(() {
      migracao = File(
        'supabase/migracoes/003_lista_espera.sql',
      ).readAsStringSync().replaceAll('\r\n', '\n');
    });

    test('tem as mesmas funções do schema.sql', () {
      for (final nome in [
        'entrar_lista_espera',
        'oferecer_vaga_ao_primeiro',
        ajudanteInterna,
        'cancelar_agendamento',
        // agendar, sair_lista_espera e remover_da_lista_espera mudaram
        // depois, nas migrações 004 e 005.
      ]) {
        expect(funcao(migracao, nome), funcao(schema, nome), reason: nome);
      }
    });

    test('não apaga dados e dá as mesmas permissões', () {
      expect(migracao, isNot(contains('drop table')));
      expect(migracao, isNot(contains('truncate')));
      expect(migracao, contains('create table if not exists lista_espera'));
      expect(migracao, contains('grant execute on function cancelar_agendamento(bigint)'));
      funcoesDoApp.forEach((nome, parametros) {
        expect(migracao, contains('grant execute on function $nome($parametros)'));
      });
      expect(
        migracao,
        contains(
          'revoke execute on function $ajudanteInterna(int) from public, anon, authenticated;',
        ),
      );
    });
  });

  test('o seed.sql leva a mesma lista de espera dos dados de exemplo', () {
    final seed = File('supabase/seed.sql').readAsStringSync();
    expect(seed, contains('truncate lista_espera,'));
    final inserts = RegExp('insert into lista_espera ').allMatches(seed).length;
    expect(inserts, criarDadosDeExemplo().listaEspera.length);
    expect(inserts, greaterThan(0));
  });

  group('SupabaseListaEsperaRepository', () {
    late MockDatabase db;

    setUpAll(() => db = criarDadosDeExemplo());

    Map<String, dynamic> linha(int id, int idUsuario, int idOferta, String nomeServico) => {
      'id_lista_espera': id,
      'id_usuario': idUsuario,
      'id_instituicao_servico': idOferta,
      'data_entrada': '2026-11-20T09:00:00',
      'status': 'aguardando',
      'instituicao_servico': {
        'servico': {
          'id_servico': idOferta,
          'nome': nomeServico,
          'categoria': 'psicologia',
          'descricao': '',
          'orientacoes': '',
        },
      },
    };

    test('a posição é contada dentro de cada serviço', () {
      final itens = montarItens([
        linha(10, 1, 11, 'Psicoterapia individual'),
        linha(11, 2, 16, 'Limpeza de pele'),
        linha(12, 3, 11, 'Psicoterapia individual'),
      ], (id) => pacienteDoEspelho(db, id));

      expect([for (final i in itens) i.posicao], [1, 1, 2]);
      expect(itens[2].servico.nome, 'Psicoterapia individual');
    });

    test('paciente fora dos dados de exemplo aparece como "Paciente N"', () {
      final maria = db.usuarios.first;
      expect(pacienteDoEspelho(db, maria.id).nome, maria.nome);
      expect(pacienteDoEspelho(db, 500001).nome, 'Paciente 500001');
    });
  });

  group('migração 004', () {
    late String migracao;

    setUpAll(() {
      migracao = File(
        'supabase/migracoes/004_agendar_sem_atalho.sql',
      ).readAsStringSync().replaceAll('\r\n', '\n');
    });

    test('agendar sem o atalho do p_recebeu_vaga', () {
      // agendar mudou de novo na 005; aqui só confere a correção da 004.
      expect(funcao(migracao, 'agendar'), isNot(contains('p_recebeu_vaga or')));
    });

    test('não apaga dados e mantém a permissão', () {
      expect(migracao, isNot(contains('drop table')));
      expect(migracao, isNot(contains('truncate')));
      expect(
        migracao,
        contains('grant execute on function agendar(int, int, text, boolean)'),
      );
    });
  });

  group('migração 005', () {
    late String migracao;

    setUpAll(() {
      migracao = File(
        'supabase/migracoes/005_vaga_concorrencia_e_fila.sql',
      ).readAsStringSync().replaceAll('\r\n', '\n');
    });

    test('tem as mesmas funções do schema.sql', () {
      for (final nome in ['agendar', 'sair_lista_espera', 'remover_da_lista_espera']) {
        expect(funcao(migracao, nome), funcao(schema, nome), reason: nome);
      }
    });

    test('não apaga dados e mantém as permissões', () {
      expect(migracao, isNot(contains('drop table')));
      expect(migracao, isNot(contains('truncate')));
      expect(migracao, contains('grant execute on function agendar(int, int, text, boolean)'));
      expect(migracao, contains('grant execute on function sair_lista_espera(bigint)'));
      expect(migracao, contains('grant execute on function remover_da_lista_espera(bigint)'));
    });
  });

  test('agendar trava o serviço (duas pessoas não pegam a última vaga)', () {
    final agendar = funcao(schema, 'agendar');
    final trava = agendar.indexOf('from instituicao_servico\n   where id_instituicao_servico = v_sh.id_instituicao_servico\n     for update;');
    expect(trava, isNot(-1));
    // A trava vem antes de contar as vagas.
    expect(trava, lessThan(agendar.indexOf('from vagas_ocupadas')));
  });

  test('quem desiste da vaga ofertada passa a vaga para o próximo', () {
    for (final nome in ['sair_lista_espera', 'remover_da_lista_espera']) {
      expect(
        funcao(schema, nome),
        contains('perform $ajudanteInterna('),
        reason: nome,
      );
    }
  });

  test('agendar ignora o p_recebeu_vaga (não dá para furar a fila)', () {
    final agendar = funcao(schema, 'agendar');
    expect(agendar, isNot(contains('p_recebeu_vaga or')));
    expect(
      agendar,
      contains(
        "v_recebeu_vaga := v_esta_na_fila and v_fila.status = 'vaga_ofertada';",
      ),
    );
  });
}
