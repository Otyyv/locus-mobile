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

/// Agendamentos gravados no Supabase. As regras (24h, 48h, vagas, um
/// agendamento por horário) ficam nas funções do supabase/schema.sql.
///
/// Demonstração: login, lista de espera e avisos continuam no mock do app.
/// Por isso cada ação também é copiada para o [_espelho] (o banco em
/// memória), para a fila e os avisos continuarem coerentes.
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

    // Regra da fila (mock): quem recebeu a vaga pode agendar mesmo esgotado,
    // e quem está esperando tem prioridade sobre os demais.
    final entradaNaFila = _espelho.fila(idOferta).where((e) => e.idUsuario == idUsuario).firstOrNull;
    final recebeuVaga = entradaNaFila?.status == StatusListaEspera.vagaOfertada;
    if (_espelho.fila(idOferta).isNotEmpty && !recebeuVaga) {
      throw const RepositoryException(
        'As vagas deste serviço estão esgotadas. Entre na lista de espera.',
      );
    }

    final linha = await _cliente.rpc(
      'agendar',
      params: {
        'p_id_usuario': idUsuario,
        'p_id_servico_horario': idServicoHorario,
        'p_observacoes': observacoes,
        'p_recebeu_vaga': recebeuVaga,
      },
    );
    final agendamento = Agendamento.fromJson(linha as Map<String, dynamic>);

    // Espelho: mantém a fila e os avisos do mock coerentes.
    _espelharAgendamento(agendamento);
    _espelharStatusHorario(idServicoHorario, StatusServicoHorario.reservado);
    if (entradaNaFila != null) {
      _espelho.atualizarEntradaFila(entradaNaFila.copyWith(status: StatusListaEspera.atendido));
    }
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
    await _cliente.rpc('confirmar_presenca', params: {'p_id_agendamento': idAgendamento});
    final detalhe = await buscar(idAgendamento);
    _espelharAgendamento(detalhe.agendamento);
    _espelho.avisarProfissionais(
      detalhe.oferta.id,
      TipoAviso.confirmacao,
      '${detalhe.paciente.nome} confirmou presença em ${Formatadores.dataHora(detalhe.inicio)}.',
    );
  });

  @override
  Future<void> cancelar(int idAgendamento) => chamarSupabase(() async {
    await _cliente.rpc('cancelar_agendamento', params: {'p_id_agendamento': idAgendamento});
    final detalhe = await buscar(idAgendamento);
    _espelharAgendamento(detalhe.agendamento);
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
    // Regra: a vaga liberada é oferecida ao primeiro da lista de espera.
    _espelho.ofertarVagaAoPrimeiroDaFila(detalhe.oferta.id);
  });

  @override
  Future<void> marcarRealizado(int idAgendamento) =>
      _registrar(idAgendamento, StatusAgendamento.realizado);

  @override
  Future<void> marcarFalta(int idAgendamento) => _registrar(idAgendamento, StatusAgendamento.falta);

  Future<void> _registrar(int idAgendamento, StatusAgendamento status) => chamarSupabase(() async {
    await _cliente.rpc(
      'registrar_atendimento',
      params: {'p_id_agendamento': idAgendamento, 'p_status': status.json},
    );
    final detalhe = await buscar(idAgendamento);
    _espelharAgendamento(detalhe.agendamento);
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
  Usuario _paciente(int idUsuario) {
    for (final u in _espelho.usuarios) {
      if (u.id == idUsuario) return u;
    }
    return Usuario(
      id: idUsuario,
      nome: 'Paciente $idUsuario',
      email: '',
      telefone: '',
      tipoUsuario: TipoUsuario.comunidadeExterna,
    );
  }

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
