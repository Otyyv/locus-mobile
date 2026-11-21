import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/mock_database.dart';
import '../../models/enums.dart';
import '../../models/horario_disponivel.dart';
import '../../models/instituicao.dart';
import '../../models/instituicao_servico.dart';
import '../../models/profissional.dart';
import '../../models/servico.dart';
import '../../models/servico_horario.dart';
import '../../models/visoes/horario_vaga.dart';
import '../../models/visoes/servico_oferta.dart';
import '../repository_exception.dart';
import '../servico_repository.dart';
import 'supabase_erros.dart';

/// Catálogo lido do Supabase (tabelas criadas pelo supabase/schema.sql).
///
/// Demonstração: a lista de espera continua no mock do app, então o
/// tamanho da fila vem do [espelho] (o banco em memória). Abrir e fechar
/// horário também é copiado para o espelho, porque a lista de espera
/// confere por ele se há horário livre antes de oferecer a vaga.
class SupabaseServicoRepository implements ServicoRepository {
  SupabaseServicoRepository(this._cliente, this._espelho);

  final SupabaseClient _cliente;
  final MockDatabase _espelho;

  static const _colunasOferta = '*, servico(*), profissional(*)';

  @override
  Future<Instituicao> buscarInstituicao() => chamarSupabase(() async {
    final linha = await _cliente.from('instituicao').select().limit(1).single();
    return Instituicao.fromJson(linha);
  });

  @override
  Future<List<ServicoOferta>> listarServicos() => chamarSupabase(() async {
    final linhas = await _cliente.from('instituicao_servico').select(_colunasOferta);
    final ocupadas = await _vagasOcupadas();
    final lista = [for (final l in linhas) _montarOferta(l, ocupadas)];
    // Mesma ordem do mock: especialidade e depois nome.
    lista.sort((a, b) {
      final porCategoria = a.servico.categoria.index.compareTo(b.servico.categoria.index);
      return porCategoria != 0 ? porCategoria : a.servico.nome.compareTo(b.servico.nome);
    });
    return lista;
  });

  @override
  Future<ServicoOferta> buscarServico(int idInstituicaoServico) => chamarSupabase(() async {
    final linha = await _cliente
        .from('instituicao_servico')
        .select(_colunasOferta)
        .eq('id_instituicao_servico', idInstituicaoServico)
        .maybeSingle();
    if (linha == null) throw const RepositoryException('Serviço não encontrado.');
    return _montarOferta(linha, await _vagasOcupadas());
  });

  @override
  Future<List<HorarioVaga>> listarHorarios(int idInstituicaoServico) => chamarSupabase(() async {
    final linhas = await _cliente
        .from('servico_horario')
        .select('*, horario_disponivel(*), profissional(*)')
        .eq('id_instituicao_servico', idInstituicaoServico);
    final agora = DateTime.now();
    return [
      for (final l in linhas) montarHorarioVaga(l),
    ].where((h) => h.inicio.isAfter(agora)).toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
  });

  @override
  Future<Profissional> buscarProfissionalDoUsuario(int idUsuario) => chamarSupabase(() async {
    final linha = await _cliente
        .from('profissional')
        .select()
        .eq('id_usuario', idUsuario)
        .limit(1)
        .maybeSingle();
    if (linha == null) {
      throw const RepositoryException('Este usuário não está vinculado a nenhum serviço.');
    }
    return Profissional.fromJson(linha);
  });

  @override
  Future<void> abrirHorario(int idServicoHorario) => chamarSupabase(() async {
    await _cliente.rpc('abrir_horario', params: {'p_id_servico_horario': idServicoHorario});
    _espelho.espelharStatusHorario(idServicoHorario, StatusServicoHorario.disponivel);
  });

  @override
  Future<void> fecharHorario(int idServicoHorario) => chamarSupabase(() async {
    await _cliente.rpc('fechar_horario', params: {'p_id_servico_horario': idServicoHorario});
    _espelho.espelharStatusHorario(idServicoHorario, StatusServicoHorario.cancelado);
  });

  // ---------------------------------------------------------------------

  Future<Map<int, int>> _vagasOcupadas() async {
    final linhas = await _cliente.from('vagas_ocupadas').select();
    return {
      for (final l in linhas) l['id_instituicao_servico'] as int: l['total'] as int,
    };
  }

  ServicoOferta _montarOferta(Map<String, dynamic> linha, Map<int, int> ocupadas) {
    final oferta = InstituicaoServico.fromJson(linha);
    return ServicoOferta(
      servico: Servico.fromJson(linha['servico'] as Map<String, dynamic>),
      oferta: oferta,
      profissionais: [
        for (final p in linha['profissional'] as List) Profissional.fromJson(p as Map<String, dynamic>),
      ],
      vagasOcupadas: ocupadas[oferta.id] ?? 0,
      pessoasNaFila: _espelho.fila(oferta.id).length,
    );
  }
}

/// Monta um [HorarioVaga] a partir de uma linha de `servico_horario` com
/// `horario_disponivel` e `profissional` embutidos.
HorarioVaga montarHorarioVaga(Map<String, dynamic> linha) {
  final profissional = linha['profissional'] as Map<String, dynamic>?;
  return HorarioVaga(
    servicoHorario: ServicoHorario.fromJson(linha),
    horario: HorarioDisponivel.fromJson(linha['horario_disponivel'] as Map<String, dynamic>),
    profissional: profissional == null ? null : Profissional.fromJson(profissional),
  );
}
