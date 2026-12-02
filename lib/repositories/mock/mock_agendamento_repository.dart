import '../../data/mock_database.dart';
import '../../models/agendamento.dart';
import '../../models/enums.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../../utils/checkin_qr.dart';
import '../../utils/formatadores.dart';
import '../../utils/regras_negocio.dart';
import '../agendamento_repository.dart';
import '../repository_exception.dart';

class MockAgendamentoRepository implements AgendamentoRepository {
  MockAgendamentoRepository(this._db);

  final MockDatabase _db;

  @override
  Future<Agendamento> agendar({
    required int idUsuario,
    required int idServicoHorario,
    String? observacoes,
  }) async {
    await _db.simularRede();

    final sh = _db.servicoHorario(idServicoHorario);
    final horario = _db.horario(sh.idHorario);
    final idOferta = sh.idInstituicaoServico;

    // Regra: cada horário gera no máximo um agendamento.
    if (sh.status != StatusServicoHorario.disponivel ||
        !horario.inicio.isAfter(DateTime.now())) {
      throw const RepositoryException(
        'Este horário não está mais disponível. Escolha outro.',
      );
    }

    // Regra: no máximo um agendamento ativo por serviço.
    final temAtivo = _db.agendamentos.any(
      (a) =>
          a.idUsuario == idUsuario &&
          a.status.isAtivo &&
          _db.ofertaDoAgendamento(a) == idOferta,
    );
    if (temAtivo) {
      throw const RepositoryException(
        'Você já tem um agendamento ativo neste serviço.',
      );
    }

    // Regra: vagas do semestre. Quem recebeu vaga da lista de espera
    // pode agendar mesmo com o serviço esgotado.
    final oferta = _db.montarOferta(_db.oferta(idOferta));
    final entradaNaFila = _db
        .fila(idOferta)
        .where((e) => e.idUsuario == idUsuario)
        .firstOrNull;
    final recebeuVaga = entradaNaFila?.status == StatusListaEspera.vagaOfertada;
    if (!oferta.temVagaLivre && !recebeuVaga) {
      throw const RepositoryException(
        'As vagas deste serviço estão esgotadas. Entre na lista de espera.',
      );
    }

    // Tudo certo: reserva o horário e cria o agendamento.
    _db.atualizarServicoHorario(
      sh.copyWith(status: StatusServicoHorario.reservado),
    );
    final texto = observacoes?.trim();
    final agendamento = Agendamento(
      id: _db.novoId(),
      idUsuario: idUsuario,
      idServicoHorario: sh.id,
      status: StatusAgendamento.agendado,
      dataSolicitacao: DateTime.now(),
      observacoes: (texto == null || texto.isEmpty) ? null : texto,
      codigoCheckin:
          CheckinQr.novoCodigo(), // proposta: ainda não está no banco
    );
    _db.agendamentos.add(agendamento);

    if (entradaNaFila != null) {
      _db.atualizarEntradaFila(
        entradaNaFila.copyWith(status: StatusListaEspera.atendido),
      );
    }

    final quando = Formatadores.dataHora(horario.inicio);
    _db.criarAviso(
      idUsuario,
      TipoAviso.confirmacao,
      'Agendamento confirmado: ${oferta.servico.nome} em $quando.',
    );
    _db.avisarProfissionais(
      idOferta,
      TipoAviso.confirmacao,
      'Novo agendamento: ${_db.nomeDoUsuario(idUsuario)} em $quando.',
    );
    return agendamento;
  }

  @override
  Future<List<AgendamentoDetalhado>> listarDoPaciente(int idUsuario) async {
    await _db.simularRede();
    return _db.agendamentos
        .where((a) => a.idUsuario == idUsuario)
        .map(_db.montarAgendamento)
        .toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
  }

  @override
  Future<List<AgendamentoDetalhado>> listarDoServicoNoDia(
    int idInstituicaoServico,
    DateTime dia,
  ) async {
    await _db.simularRede();
    return _db.agendamentos
        .where((a) => _db.ofertaDoAgendamento(a) == idInstituicaoServico)
        .map(_db.montarAgendamento)
        .where((d) => Formatadores.mesmoDia(d.inicio, dia))
        .toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
  }

  @override
  Future<AgendamentoDetalhado> buscar(int idAgendamento) async {
    await _db.simularRede();
    return _db.montarAgendamento(_db.agendamento(idAgendamento));
  }

  @override
  Future<void> confirmarPresenca(int idAgendamento) async {
    await _db.simularRede();
    final detalhe = _db.montarAgendamento(_db.agendamento(idAgendamento));

    if (!RegrasNegocio.podeConfirmarPresenca(
      detalhe.status,
      detalhe.inicio,
      DateTime.now(),
    )) {
      final horas = RegrasNegocio.janelaConfirmacaoPresenca.inHours;
      throw RepositoryException(
        detalhe.status == StatusAgendamento.agendado
            ? 'A confirmação de presença abre $horas horas antes do atendimento.'
            : 'Este agendamento não pode mais ser confirmado.',
      );
    }

    _db.atualizarAgendamento(
      detalhe.agendamento.copyWith(status: StatusAgendamento.confirmado),
    );
    _db.avisarProfissionais(
      detalhe.oferta.id,
      TipoAviso.confirmacao,
      '${detalhe.paciente.nome} confirmou presença em '
      '${Formatadores.dataHora(detalhe.inicio)}.',
    );
  }

  @override
  Future<void> cancelar(int idAgendamento) async {
    await _db.simularRede();
    final detalhe = _db.montarAgendamento(_db.agendamento(idAgendamento));

    if (!RegrasNegocio.podeCancelar(
      detalhe.status,
      detalhe.inicio,
      DateTime.now(),
    )) {
      final horas = RegrasNegocio.antecedenciaMinimaCancelamento.inHours;
      throw RepositoryException(
        detalhe.status.isAtivo
            ? 'Cancelamentos só são permitidos até $horas horas antes do '
                  'atendimento. Entre em contato com a clínica.'
            : 'Este agendamento não pode ser cancelado.',
      );
    }

    // 1) Cancela e libera o horário.
    _db.atualizarAgendamento(
      detalhe.agendamento.copyWith(status: StatusAgendamento.cancelado),
    );
    final sh = _db.servicoHorario(detalhe.agendamento.idServicoHorario);
    _db.atualizarServicoHorario(
      sh.copyWith(status: StatusServicoHorario.disponivel),
    );

    // 2) Avisos para o paciente e para os profissionais.
    final quando = Formatadores.dataHora(detalhe.inicio);
    _db.criarAviso(
      detalhe.paciente.id,
      TipoAviso.cancelamento,
      'Você cancelou ${detalhe.servico.nome} de $quando.',
    );
    _db.avisarProfissionais(
      detalhe.oferta.id,
      TipoAviso.cancelamento,
      '${detalhe.paciente.nome} cancelou o atendimento de $quando. '
      'O horário foi liberado.',
    );

    // 3) Regra: a vaga liberada é oferecida ao primeiro da lista de espera.
    _db.ofertarVagaAoPrimeiroDaFila(detalhe.oferta.id);
  }

  // Obs.: "realizado" e "falta" só aparecem nas telas do prestador.
  // Na API real, o servidor também deve conferir o perfil de quem chama.

  @override
  Future<void> marcarRealizado(int idAgendamento) =>
      _registrarAtendimento(idAgendamento, StatusAgendamento.realizado);

  @override
  Future<void> marcarFalta(int idAgendamento) =>
      _registrarAtendimento(idAgendamento, StatusAgendamento.falta);

  Future<void> _registrarAtendimento(
    int idAgendamento,
    StatusAgendamento novoStatus,
  ) async {
    await _db.simularRede();
    final detalhe = _db.montarAgendamento(_db.agendamento(idAgendamento));

    if (!RegrasNegocio.podeRegistrarAtendimento(
      detalhe.status,
      detalhe.inicio,
      DateTime.now(),
    )) {
      throw RepositoryException(
        detalhe.status.isAtivo
            ? 'Só é possível registrar após o horário do atendimento.'
            : 'Este atendimento já foi registrado como '
                  '"${detalhe.status.label}".',
      );
    }

    _db.atualizarAgendamento(detalhe.agendamento.copyWith(status: novoStatus));

    if (novoStatus == StatusAgendamento.falta) {
      _db.criarAviso(
        detalhe.paciente.id,
        TipoAviso.atendimento,
        'Registramos sua falta em ${detalhe.servico.nome} no dia '
        '${Formatadores.dataCurta(detalhe.inicio)}. Se não puder comparecer, '
        'cancele com antecedência para liberar a vaga para outra pessoa.',
      );
    }
  }
}
