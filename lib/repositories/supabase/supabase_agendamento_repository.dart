import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/mock_database.dart';
import '../../models/agendamento.dart';
import '../../models/enums.dart';
import '../../models/horario_disponivel.dart';
import '../../models/instituicao_servico.dart';
import '../../models/profissional.dart';
import '../../models/servico.dart';
import '../../models/servico_horario.dart';
import '../../models/usuario.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../../utils/formatadores.dart';
import '../agendamento_repository.dart';
import '../repository_exception.dart';
import 'supabase_erros.dart';
import 'supabase_lista_espera_repository.dart' show pacienteDoEspelho;

/// Agendamentos gravados no Supabase. As regras (24h, 48h, vagas, um
/// agendamento por horário) ficam nas funções do supabase/schema.sql.
///
/// Demonstração: login e avisos continuam no mock do app. Por isso cada
/// ação também é copiada para o [_espelho] (o banco em memória), para os
/// avisos continuarem coerentes. A lista de espera está no banco.
class SupabaseAgendamentoRepository implements AgendamentoRepository {
  SupabaseAgendamentoRepository(this._cliente, this._espelho);

  final SupabaseClient _cliente;
  final MockDatabase _espelho;

  static const _colunas =
      '*, servico_horario!inner(*, horario_disponivel(*), profissional(*), '
      'instituicao_servico(*, servico(*)))';

  @override
  Future<Agendamento> agendar({
    required int idUsuario,
    required int idServicoHorario,
    String? observacoes,
  }) => chamarSupabase(() async {
    final sh = await _servicoHorario(idServicoHorario);
    final idOferta = sh.idInstituicaoServico;

    // A lista de espera está no banco: a função agendar confere a fila
    // (quem recebeu a vaga pode agendar mesmo esgotado) e tira o paciente
    // dela depois de agendar.
    final linha = await _cliente.rpc(
      'agendar',
      params: {
        'p_id_usuario': idUsuario,
        'p_id_servico_horario': idServicoHorario,
        'p_observacoes': observacoes,
      },
    );
    final agendamento = Agendamento.fromJson(linha as Map<String, dynamic>);

    // Daqui para baixo o agendamento JÁ foi gravado no banco. Se a busca
    // dos detalhes falhar, só os avisos ficam de fora: a tela não pode
    // mostrar "Sem conexão" para uma ação que deu certo.
    _espelharAgendamento(agendamento);
    _espelharStatusHorario(idServicoHorario, StatusServicoHorario.reservado);
    try {
      final detalhe = await buscar(agendamento.id);
      final quando = Formatadores.dataHora(detalhe.inicio);
      _espelho.criarAviso(
        idUsuario,
        TipoAviso.confirmacao,
        'Agendamento confirmado: ${detalhe.servico.nome} em $quando.',
      );
      _espelho.avisarProfissionais(
        idOferta,
        TipoAviso.confirmacao,
        'Novo agendamento: ${detalhe.paciente.nome} em $quando.',
      );
    } on Object catch (e) {
      debugPrint('Agendamento gravado, mas os avisos falharam: $e');
    }
    return agendamento;
  });

  @override
  Future<List<AgendamentoDetalhado>> listarDoPaciente(int idUsuario) => chamarSupabase(() async {
    final linhas = await _cliente.from('agendamento').select(_colunas).eq('id_usuario', idUsuario);
    return [for (final l in linhas) _montar(l)]..sort((a, b) => a.inicio.compareTo(b.inicio));
  });

  @override
  Future<List<AgendamentoDetalhado>> listarDoServicoNoDia(int idInstituicaoServico, DateTime dia) =>
      chamarSupabase(() async {
        final linhas = await _cliente
            .from('agendamento')
            .select(_colunas)
            .eq('servico_horario.id_instituicao_servico', idInstituicaoServico);
        return [for (final l in linhas) _montar(l)]
            .where((d) => Formatadores.mesmoDia(d.inicio, dia))
            .toList()
          ..sort((a, b) => a.inicio.compareTo(b.inicio));
      });

  @override
  Future<AgendamentoDetalhado> buscar(int idAgendamento) => chamarSupabase(() async {
    final linha = await _cliente
        .from('agendamento')
        .select(_colunas)
        .eq('id_agendamento', idAgendamento)
        .maybeSingle();
    if (linha == null) throw const RepositoryException('Agendamento não encontrado.');
    return _montar(linha);
  });

  @override
  Future<void> confirmarPresenca(int idAgendamento) => chamarSupabase(() async {
    // Busca os detalhes ANTES de gravar: se a conexão cair depois, a ação
    // já deu certo e o resto é feito sem internet.
    final detalhe = await buscar(idAgendamento);
    await _cliente.rpc('confirmar_presenca', params: {'p_id_agendamento': idAgendamento});
    _espelharAgendamento(detalhe.agendamento.copyWith(status: StatusAgendamento.confirmado));
    _espelho.avisarProfissionais(
      detalhe.oferta.id,
      TipoAviso.confirmacao,
      '${detalhe.paciente.nome} confirmou presença em ${Formatadores.dataHora(detalhe.inicio)}.',
    );
  });

  @override
  Future<void> cancelar(int idAgendamento) => chamarSupabase(() async {
    // Busca os detalhes ANTES de gravar: se a conexão cair depois, o
    // cancelamento já deu certo e os avisos são feitos sem internet.
    final detalhe = await buscar(idAgendamento);
    // O banco devolve quem da lista de espera recebeu a vaga (ou null).
    final recebeuVaga = await _cliente.rpc(
      'cancelar_agendamento',
      params: {'p_id_agendamento': idAgendamento},
    ) as int?;
    _espelharAgendamento(detalhe.agendamento.copyWith(status: StatusAgendamento.cancelado));
    _espelharStatusHorario(detalhe.agendamento.idServicoHorario, StatusServicoHorario.disponivel);

    final quando = Formatadores.dataHora(detalhe.inicio);
    _espelho.criarAviso(
      detalhe.paciente.id,
      TipoAviso.cancelamento,
      'Você cancelou ${detalhe.servico.nome} de $quando.',
    );
    _espelho.avisarProfissionais(
      detalhe.oferta.id,
      TipoAviso.cancelamento,
      '${detalhe.paciente.nome} cancelou o atendimento de $quando. O horário foi liberado.',
    );
    // Regra: a vaga liberada é oferecida ao primeiro da lista de espera
    // (feito pela função cancelar_agendamento; aqui só o aviso).
    if (recebeuVaga != null) {
      _espelho.avisarVagaOfertada(recebeuVaga, detalhe.oferta.id);
    }
  });

  @override
  Future<void> marcarRealizado(int idAgendamento) =>
      _registrar(idAgendamento, StatusAgendamento.realizado);

  @override
  Future<void> marcarFalta(int idAgendamento) => _registrar(idAgendamento, StatusAgendamento.falta);

  Future<void> _registrar(int idAgendamento, StatusAgendamento status) => chamarSupabase(() async {
    // Detalhes antes de gravar (mesmo motivo de confirmarPresenca).
    final detalhe = await buscar(idAgendamento);
    await _cliente.rpc(
      'registrar_atendimento',
      params: {'p_id_agendamento': idAgendamento, 'p_status': status.json},
    );
    _espelharAgendamento(detalhe.agendamento.copyWith(status: status));
    if (status == StatusAgendamento.falta) {
      _espelho.criarAviso(
        detalhe.paciente.id,
        TipoAviso.atendimento,
        'Registramos sua falta em ${detalhe.servico.nome} no dia '
        '${Formatadores.dataCurta(detalhe.inicio)}. Se não puder comparecer, '
        'cancele com antecedência para liberar a vaga para outra pessoa.',
      );
    }
  });

  // ---------------------------------------------------------------------

  Future<ServicoHorario> _servicoHorario(int id) async {
    final linha = await _cliente
        .from('servico_horario')
        .select()
        .eq('id_servico_horario', id)
        .maybeSingle();
    if (linha == null) throw const RepositoryException('Horário não encontrado.');
    return ServicoHorario.fromJson(linha);
  }

  AgendamentoDetalhado _montar(Map<String, dynamic> linha) {
    final sh = linha['servico_horario'] as Map<String, dynamic>;
    final oferta = sh['instituicao_servico'] as Map<String, dynamic>;
    final profissional = sh['profissional'] as Map<String, dynamic>?;
    final agendamento = Agendamento.fromJson(linha);
    return AgendamentoDetalhado(
      agendamento: agendamento,
      horario: HorarioDisponivel.fromJson(sh['horario_disponivel'] as Map<String, dynamic>),
      servico: Servico.fromJson(oferta['servico'] as Map<String, dynamic>),
      oferta: InstituicaoServico.fromJson(oferta),
      profissional: profissional == null ? null : Profissional.fromJson(profissional),
      paciente: _paciente(agendamento.idUsuario),
    );
  }

  /// O login está no mock, então os dados do paciente vêm de lá.
  Usuario _paciente(int idUsuario) => pacienteDoEspelho(_espelho, idUsuario);

  void _espelharAgendamento(Agendamento a) {
    final i = _espelho.agendamentos.indexWhere((x) => x.id == a.id);
    if (i >= 0) {
      _espelho.agendamentos[i] = a;
    } else {
      _espelho.agendamentos.add(a);
    }
  }

  void _espelharStatusHorario(int idServicoHorario, StatusServicoHorario status) {
    final i = _espelho.servicoHorarios.indexWhere((x) => x.id == idServicoHorario);
    if (i >= 0) {
      _espelho.servicoHorarios[i] = _espelho.servicoHorarios[i].copyWith(status: status);
    }
  }
}
