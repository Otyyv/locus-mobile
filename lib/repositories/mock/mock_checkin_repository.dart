import '../../data/mock_database.dart';
import '../../models/agendamento.dart';
import '../../models/enums.dart';
import '../../utils/checkin_qr.dart';
import '../../utils/formatadores.dart';
import '../../utils/regras_negocio.dart';
import '../checkin_repository.dart';
import '../repository_exception.dart';

class MockCheckinRepository implements CheckinRepository {
  MockCheckinRepository(this._db, {DateTime Function()? relogio})
    : _agora = relogio ?? DateTime.now;

  final MockDatabase _db;

  /// "Que horas são?" Os testes podem trocar por um relógio fixo.
  final DateTime Function() _agora;

  @override
  Future<ResultadoCheckin> registrar({
    required int idInstituicaoServico,
    required String conteudoQr,
  }) async {
    await _db.simularRede();

    // 1) É um QR de check-in do Vitta, com o código certo?
    // A mensagem é a mesma nos dois casos, para não dar pistas de quais
    // agendamentos existem.
    const invalido = RepositoryException(
      'QR Code inválido. Peça para o paciente abrir o QR pelo app.',
    );
    final leitura = CheckinQr.ler(conteudoQr);
    if (leitura == null) throw invalido;
    final agendamento = _buscar(leitura.idAgendamento);
    if (agendamento == null || agendamento.codigoCheckin != leitura.codigo) {
      throw invalido;
    }

    final detalhe = _db.montarAgendamento(agendamento);

    // 2) É do serviço deste prestador?
    if (detalhe.oferta.id != idInstituicaoServico) {
      throw RepositoryException(
        'Este atendimento é de ${detalhe.servico.nome}, não do seu serviço.',
      );
    }

    // 3) Já tinha feito? Mostra a hora da primeira leitura, sem erro.
    if (agendamento.fezCheckin) {
      return ResultadoCheckin(atendimento: detalhe, jaTinhaFeito: true);
    }

    // 4) Regras: atendimento ativo e dentro da janela de horário.
    final agora = _agora();
    if (!RegrasNegocio.podeFazerCheckin(
      detalhe.status,
      detalhe.inicio,
      agora,
    )) {
      throw RepositoryException(
        _motivoRecusa(detalhe.status, detalhe.inicio, agora),
      );
    }

    final atualizado = agendamento.copyWith(dataCheckin: agora);
    _db.atualizarAgendamento(atualizado);
    _db.criarAviso(
      agendamento.idUsuario,
      TipoAviso.atendimento,
      'Check-in feito às ${Formatadores.hora(agora)} em '
      '${detalhe.servico.nome}. Aguarde ser chamado(a).',
    );

    return ResultadoCheckin(
      atendimento: _db.montarAgendamento(atualizado),
      jaTinhaFeito: false,
    );
  }

  Agendamento? _buscar(int id) {
    for (final a in _db.agendamentos) {
      if (a.id == id) return a;
    }
    return null;
  }

  static String _motivoRecusa(
    StatusAgendamento status,
    DateTime inicio,
    DateTime agora,
  ) {
    if (!status.isAtivo) {
      return 'Este atendimento está como "${status.label}".';
    }
    final abertura = inicio.subtract(RegrasNegocio.checkinAbreAntes);
    if (agora.isBefore(abertura)) {
      return 'O check-in abre às ${Formatadores.hora(abertura)} de '
          '${Formatadores.dataCurta(abertura)}.';
    }
    return 'O prazo do check-in deste atendimento já passou.';
  }
}
