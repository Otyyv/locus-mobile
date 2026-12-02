import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/mock_database.dart';
import '../../models/enums.dart';
import '../../models/lista_espera.dart';
import '../../models/servico.dart';
import '../../models/usuario.dart';
import '../../models/visoes/item_lista_espera.dart';
import '../lista_espera_repository.dart';
import 'supabase_erros.dart';

/// Lista de espera gravada no Supabase (Parte 4). As regras (não entrar
/// duas vezes, só entrar sem vaga livre, oferecer só com horário livre)
/// ficam nas funções do supabase/schema.sql.
///
/// Os avisos ainda estão no mock do app, então são criados no [_espelho]
/// (o banco em memória) com os mesmos textos do mock.
class SupabaseListaEsperaRepository implements ListaEsperaRepository {
  SupabaseListaEsperaRepository(this._cliente, this._espelho);

  final SupabaseClient _cliente;
  final MockDatabase _espelho;

  /// Status de quem ainda está na fila (iguais a [StatusListaEspera.isNaFila]).
  static final statusNaFila = [
    for (final s in StatusListaEspera.values)
      if (s.isNaFila) s.json,
  ];

  static const _colunas = '*, instituicao_servico(servico(*))';

  @override
  Future<ListaEspera> entrar({
    required int idUsuario,
    required int idInstituicaoServico,
  }) => chamarSupabase(() async {
    final linha = await _cliente.rpc(
      'entrar_lista_espera',
      params: {
        'p_id_usuario': idUsuario,
        'p_id_instituicao_servico': idInstituicaoServico,
      },
    );
    final entrada = ListaEspera.fromJson(linha as Map<String, dynamic>);

    // O paciente já entrou na fila. Se a leitura da posição falhar (ex.:
    // a conexão caiu agora), fica só sem o aviso: não pode virar
    // "Sem conexão", senão ele tenta de novo e ouve "você já está na fila".
    try {
      final fila = await listarDoServico(idInstituicaoServico);
      final posicao = fila.indexWhere((i) => i.id == entrada.id) + 1;
      _espelho.avisarEntradaNaFila(idUsuario, idInstituicaoServico, posicao);
    } on Object catch (e) {
      debugPrint('Entrou na fila, mas não deu para avisar a posição: $e');
    }
    return entrada;
  });

  @override
  Future<void> sair(int idListaEspera) => chamarSupabase(() async {
    await _cliente.rpc(
      'sair_lista_espera',
      params: {'p_id_lista_espera': idListaEspera},
    );
  });

  @override
  Future<List<ItemListaEspera>> listarDoPaciente(int idUsuario) =>
      chamarSupabase(() async {
        final minhas = await _cliente
            .from('lista_espera')
            .select('id_instituicao_servico')
            .eq('id_usuario', idUsuario)
            .inFilter('status', statusNaFila);
        final servicos = {
          for (final l in minhas) l['id_instituicao_servico'] as int,
        };
        if (servicos.isEmpty) return [];

        // A posição depende de quem está na frente, então busca as filas
        // inteiras dos serviços em que o paciente está.
        final linhas = await _filas(servicos.toList());
        return montarItens(linhas, _paciente)
            .where((i) => i.entrada.idUsuario == idUsuario)
            .toList();
      });

  @override
  Future<List<ItemListaEspera>> listarDoServico(int idInstituicaoServico) =>
      chamarSupabase(() async {
        final linhas = await _filas([idInstituicaoServico]);
        return montarItens(linhas, _paciente);
      });

  @override
  Future<void> oferecerVagaAoPrimeiro(int idInstituicaoServico) =>
      chamarSupabase(() async {
        final idUsuario = await _cliente.rpc(
          'oferecer_vaga_ao_primeiro',
          params: {'p_id_instituicao_servico': idInstituicaoServico},
        );
        _espelho.avisarVagaOfertada(idUsuario as int, idInstituicaoServico);
      });

  @override
  Future<void> removerDaFila(int idListaEspera) => chamarSupabase(() async {
    final linha = await _cliente.rpc(
      'remover_da_lista_espera',
      params: {'p_id_lista_espera': idListaEspera},
    );
    final entrada = ListaEspera.fromJson(linha as Map<String, dynamic>);
    _espelho.avisarSaidaDaFila(entrada.idUsuario, entrada.idInstituicaoServico);
  });

  // ---------------------------------------------------------------------

  /// Quem está na fila dos serviços, em ordem de chegada.
  Future<List<Map<String, dynamic>>> _filas(List<int> idsServico) =>
      _cliente
          .from('lista_espera')
          .select(_colunas)
          .inFilter('id_instituicao_servico', idsServico)
          .inFilter('status', statusNaFila)
          // ascending: o padrão do Supabase é do maior para o menor.
          .order('data_entrada', ascending: true)
          .order('id_lista_espera', ascending: true);

  /// O login está no mock, então os dados do paciente vêm de lá.
  Usuario _paciente(int idUsuario) => pacienteDoEspelho(_espelho, idUsuario);
}

/// Monta os itens de tela a partir das linhas de `lista_espera` (com o
/// serviço embutido), já em ordem de chegada. A posição é contada dentro
/// de cada serviço: 1 = primeiro da fila.
List<ItemListaEspera> montarItens(
  List<Map<String, dynamic>> linhas,
  Usuario Function(int idUsuario) paciente,
) {
  final itens = <ItemListaEspera>[];
  final contagem = <int, int>{}; // quantos já passaram, por serviço
  for (final l in linhas) {
    final entrada = ListaEspera.fromJson(l);
    final oferta = l['instituicao_servico'] as Map<String, dynamic>;
    final posicao = contagem.update(
      entrada.idInstituicaoServico,
      (n) => n + 1,
      ifAbsent: () => 1,
    );
    itens.add(
      ItemListaEspera(
        entrada: entrada,
        servico: Servico.fromJson(oferta['servico'] as Map<String, dynamic>),
        paciente: paciente(entrada.idUsuario),
        posicao: posicao,
      ),
    );
  }
  return itens;
}

/// Paciente dos dados de exemplo (o login está no mock). Quem não está lá
/// (ex.: entrou com o Google em outro celular) aparece como "Paciente N".
Usuario pacienteDoEspelho(MockDatabase espelho, int idUsuario) =>
    espelho.pacienteOuGenerico(idUsuario);
