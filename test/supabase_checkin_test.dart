import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:locus_mobile/data/dados_exemplo.dart';
import 'package:locus_mobile/repositories/mock/mock_agendamento_repository.dart';
import 'package:locus_mobile/repositories/repository_exception.dart';
import 'package:locus_mobile/repositories/supabase/supabase_checkin_repository.dart';
import 'package:locus_mobile/utils/checkin_qr.dart';
import 'package:locus_mobile/utils/regras_negocio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Check-in no Supabase (passo 4 de docs/propostas/checkin-qrcode.md).
//
// Estes testes NÃO acessam o banco. São "testes de contrato": leem o
// supabase/schema.sql e conferem se o banco e o app falam a mesma língua
// (mesmas mensagens, mesmo alfabeto do código, mesma janela de horário).
// Se alguém mudar a regra só de um lado, o teste avisa.
//
// O teste no banco de verdade é manual: veja supabase/LEIA-ME.md.

void main() {
  late String schema;

  setUpAll(() async {
    await initializeDateFormatting('pt_BR'); // datas dos dados de exemplo
    schema = File('supabase/schema.sql').readAsStringSync();
  });

  /// Trecho do schema.sql entre `create or replace function <nome>` e o
  /// fim da função (`end $$;`).
  String funcao(String nome) {
    final inicio = schema.indexOf('create or replace function $nome(');
    expect(inicio, isNot(-1), reason: 'função $nome no schema.sql');
    final fim = schema.indexOf(r'end $$;', inicio);
    return schema.substring(inicio, fim);
  }

  group('schema.sql x app', () {
    test('a função fazer_checkin existe e o app pode chamá-la', () {
      funcao('fazer_checkin');
      expect(
        schema,
        contains('grant execute on function fazer_checkin(int, bigint, text)'),
      );
    });

    test('a migração 001 tem as mesmas funções do schema.sql', () {
      final migracao = File('supabase/migracoes/001_checkin.sql')
          .readAsStringSync();
      String trecho(String texto, String nome) {
        final inicio = texto.indexOf('create or replace function $nome(');
        return texto.substring(inicio, texto.indexOf(r'end $$;', inicio));
      }

      for (final nome in ['gerar_codigo_checkin', 'fazer_checkin']) {
        // Iguais, ignorando a diferença de fim de linha (Windows x Linux).
        expect(
          trecho(migracao, nome).replaceAll('\r\n', '\n'),
          trecho(schema, nome).replaceAll('\r\n', '\n'),
          reason: nome,
        );
      }
      expect(migracao, contains('add column if not exists codigo_checkin'));
      expect(migracao, contains('add column if not exists data_checkin'));
      expect(migracao, isNot(contains('drop table')));
    });

    test('o agendamento tem as colunas do check-in', () {
      expect(schema, contains('codigo_checkin     text not null default'));
      expect(schema, contains('data_checkin       timestamp'));
    });

    test('mesmas mensagens do MockCheckinRepository', () {
      final sql = funcao('fazer_checkin');
      for (final mensagem in [
        SupabaseCheckinRepository.qrInvalido,
        'não do seu serviço.',
        'Este atendimento está como',
        'O check-in abre às',
        'O prazo do check-in deste atendimento já passou.',
      ]) {
        expect(sql, contains(mensagem), reason: mensagem);
      }
    });

    test('mesma janela de RegrasNegocio (1 hora antes, 30 min depois)', () {
      final sql = funcao('fazer_checkin');
      expect(RegrasNegocio.checkinAbreAntes, const Duration(hours: 1));
      expect(RegrasNegocio.checkinFechaDepois, const Duration(minutes: 30));
      expect(sql, contains("v_inicio - interval '1 hour'"));
      expect(sql, contains("v_inicio + interval '30 minutes'"));
    });

    test('o código do banco é aceito pelo app (mesmo alfabeto e tamanho)', () {
      final sql = funcao('gerar_codigo_checkin');
      final alfabeto = RegExp(r"alfabeto constant text := '(\w+)'")
          .firstMatch(sql)!
          .group(1)!;
      final posicoes = RegExp(r'array\[([\d, ]+)\]').firstMatch(sql)!.group(1)!;

      // Mesmo tamanho: uma letra por posição sorteada.
      expect(posicoes.split(','), hasLength(CheckinQr.tamanhoCodigo));
      // Toda letra que o banco pode sortear é aceita pelo app...
      for (final letra in alfabeto.split('')) {
        final codigo = letra * CheckinQr.tamanhoCodigo;
        expect(
          CheckinQr.ler('locus:checkin:1:$codigo'),
          isNotNull,
          reason: letra,
        );
      }
      // ...e o banco não usa as que se confundem.
      for (final letra in ['0', 'O', '1', 'I', 'L']) {
        expect(alfabeto, isNot(contains(letra)), reason: letra);
      }
    });
  });

  group('SupabaseCheckinRepository', () {
    test('QR que não é do Vitta é recusado sem ir ao banco', () async {
      // Endereço que não existe: se o repositório tentasse ir ao banco, o
      // erro seria de conexão, e não a mensagem de QR inválido.
      final cliente = SupabaseClient('http://127.0.0.1:9', 'chave-de-teste');
      final db = criarDadosDeExemplo();
      final repositorio = SupabaseCheckinRepository(
        cliente,
        MockAgendamentoRepository(db),
        db,
      );

      await expectLater(
        repositorio.registrar(
          idInstituicaoServico: 13,
          conteudoQr: 'https://www.unit.br',
        ),
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.mensagem,
            'mensagem',
            SupabaseCheckinRepository.qrInvalido,
          ),
        ),
      );
    });
  });
}
