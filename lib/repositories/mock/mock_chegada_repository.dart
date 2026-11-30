import 'dart:async';

import '../../data/mock_database.dart';
import '../../models/enums.dart';
import '../../models/visoes/agendamento_detalhado.dart';
import '../../services/lembretes.dart';
import '../../utils/alertas_atendimento.dart';
import '../../utils/regras_negocio.dart';
import '../chegada_repository.dart';
import '../repository_exception.dart';

/// "Cheguei" com os dados de exemplo (em memória).
///
/// Demonstração em um celular só: com [simularConfirmacao], o "prestador"
/// confirma a chegada sozinho depois de [esperaConfirmacao], e o alerta de
/// check-in confirmado (com o tempo de espera) toca no próprio aparelho.
///   flutter run --dart-define=DEMO_ALERTAS=true
class MockChegadaRepository implements ChegadaRepository {
  MockChegadaRepository(
    this._db, {
    DateTime Function()? relogio,
    this.alerta,
    this.simularConfirmacao = false,
    this.esperaConfirmacao = const Duration(seconds: 10),
  }) : _agora = relogio ?? DateTime.now;

  final MockDatabase _db;
  final DateTime Function() _agora;
  final AlertaImediato? alerta;
  final bool simularConfirmacao;
  final Duration esperaConfirmacao;

  /// Nos dados de exemplo, a hora do aviso já vem no próprio agendamento
  /// (`agendamento.dataChegada`).
  @override
  DateTime? chegadaAvisada(int idAgendamento) => null;

  @override
  bool get demonstracao => simularConfirmacao;

  @override
  Future<AgendamentoDetalhado> avisarChegada(
    AgendamentoDetalhado atendimento,
  ) async {
    await _db.simularRede();
    final atual = _db.agendamento(atendimento.id);
    if (atual.codigoCheckin != atendimento.agendamento.codigoCheckin) {
      throw const RepositoryException(mensagemChegadaInvalida);
    }
    final detalhe = _db.montarAgendamento(atual);

    // Já avisou (ou o prestador já confirmou): não é erro.
    if (atual.avisouChegada || atual.fezCheckin) return detalhe;

    final agora = _agora();
    // Na demonstração vale a qualquer hora (só precisa estar ativo).
    final permitido = simularConfirmacao
        ? detalhe.status.isAtivo
        : RegrasNegocio.podeFazerCheckin(detalhe.status, detalhe.inicio, agora);
    if (!permitido) {
      throw RepositoryException(
        motivoChegadaRecusada(detalhe.status, detalhe.inicio, agora),
      );
    }

    final novo = atual.copyWith(dataChegada: agora);
    _db.atualizarAgendamento(novo);
    final atualizado = _db.montarAgendamento(novo);
    _db.avisarProfissionais(
      atualizado.oferta.id,
      TipoAviso.atendimento,
      textoChegadaPrestador(atualizado),
    );

    if (simularConfirmacao) {
      // Demonstração num celular só: toca aqui o alerta que iria para o
      // celular do prestador e, depois, o do check-in confirmado.
      await alerta?.alertar(
        id: (atualizado.id % 100000000) * 10 + 7,
        titulo: tituloChegadaPrestador,
        texto: textoChegadaPrestador(atualizado),
      );
      unawaited(
        Future<void>.delayed(
          esperaConfirmacao,
          () => _confirmarSozinho(atualizado.id),
        ),
      );
    }
    return atualizado;
  }

  /// Demonstração: faz o papel do prestador que leu o QR.
  Future<void> _confirmarSozinho(int idAgendamento) async {
    final atual = _db.agendamento(idAgendamento);
    if (atual.fezCheckin) return;
    final agora = _agora();
    _db.atualizarAgendamento(atual.copyWith(dataCheckin: agora));
    final detalhe = _db.montarAgendamento(_db.agendamento(idAgendamento));
    final texto = textoCheckinConfirmado(detalhe, agora);
    _db.criarAviso(detalhe.paciente.id, TipoAviso.atendimento, texto);
    await alerta?.alertar(
      id: (idAgendamento % 100000000) * 10 + 8,
      titulo: tituloCheckinConfirmado,
      texto: texto,
    );
  }
}
