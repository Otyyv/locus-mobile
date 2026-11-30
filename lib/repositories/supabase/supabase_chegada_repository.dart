import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/visoes/agendamento_detalhado.dart';
import '../../services/lembretes.dart';
import '../../services/monitor_alertas.dart';
import '../../utils/alertas_atendimento.dart';
import '../../utils/checkin_qr.dart';
import '../../utils/regras_negocio.dart';
import '../checkin_repository.dart';
import '../chegada_repository.dart';
import '../repository_exception.dart';

/// "Cheguei à clínica" com o Supabase.
///
/// O aviso vai direto para o celular dos prestadores do serviço pelo
/// Realtime (Broadcast, veja MonitorAlertas). Nada é gravado no banco, por
/// isso não precisa de migração; a hora do aviso fica guardada neste
/// aparelho ([chegadaAvisada]) para a etiqueta "Cheguei às...". O que vale
/// no banco é o check-in, quando o prestador lê o QR (`fazer_checkin`).
///
/// Demonstração num celular só ([simularConfirmacao], DEMO_ALERTAS): o
/// alerta do prestador toca aqui e, depois de [esperaConfirmacao], o
/// check-in é feito de verdade no Supabase, como se o prestador tivesse
/// lido o QR; então toca o alerta de check-in confirmado.
class SupabaseChegadaRepository implements ChegadaRepository {
  SupabaseChegadaRepository(
    this._monitor, {
    DateTime Function()? relogio,
    this.alerta,
    this.checkinDemo,
    this.simularConfirmacao = false,
    this.esperaConfirmacao = const Duration(seconds: 10),
  }) : _agora = relogio ?? DateTime.now;

  final MonitorAlertas _monitor;
  final DateTime Function() _agora;
  final AlertaImediato? alerta;

  /// Usado só na demonstração, para fazer o check-in sozinho.
  final CheckinRepository? checkinDemo;
  final bool simularConfirmacao;
  final Duration esperaConfirmacao;

  final _chegadas = <int, DateTime>{};

  @override
  DateTime? chegadaAvisada(int idAgendamento) => _chegadas[idAgendamento];

  @override
  bool get demonstracao => simularConfirmacao;

  @override
  Future<AgendamentoDetalhado> avisarChegada(AgendamentoDetalhado a) async {
    if (a.agendamento.codigoCheckin == null) {
      throw const RepositoryException(mensagemChegadaInvalida);
    }
    // Já avisou (ou o prestador já confirmou): não é erro.
    final jaAvisou = _chegadas[a.id];
    if (jaAvisou != null || a.agendamento.fezCheckin) {
      return _comChegada(a, jaAvisou ?? a.agendamento.dataCheckin!);
    }
    final agora = _agora();

    // Demonstração num celular só: não depende da internet nem do horário
    // do atendimento no banco. O alerta do prestador toca aqui mesmo.
    if (simularConfirmacao) {
      if (!a.status.isAtivo) {
        throw RepositoryException(
          motivoChegadaRecusada(a.status, a.inicio, agora),
        );
      }
      _chegadas[a.id] = agora;
      await alerta?.alertar(
        id: (a.id % 100000000) * 10 + 7,
        titulo: tituloChegadaPrestador,
        texto: textoChegadaPrestador(a),
      );
      unawaited(
        Future<void>.delayed(esperaConfirmacao, () => _confirmarSozinho(a)),
      );
      return _comChegada(a, agora);
    }

    if (!RegrasNegocio.podeFazerCheckin(a.status, a.inicio, agora)) {
      throw RepositoryException(
        motivoChegadaRecusada(a.status, a.inicio, agora),
      );
    }
    try {
      await _monitor.avisarChegada(a);
    } on Object catch (e) {
      debugPrint('Aviso de chegada não enviado: $e');
      throw const RepositoryException(
        'Não foi possível avisar o profissional. Confira a internet e '
        'tente de novo.',
      );
    }
    _chegadas[a.id] = agora;
    return _comChegada(a, agora);
  }

  /// Demonstração: faz o papel do prestador que leu o QR. Dentro do
  /// horário do check-in, grava o check-in de verdade no Supabase; fora
  /// dele (ou sem internet), só toca o alerta.
  Future<void> _confirmarSozinho(AgendamentoDetalhado a) async {
    if (RegrasNegocio.podeFazerCheckin(a.status, a.inicio, _agora())) {
      try {
        await checkinDemo?.registrar(
          idInstituicaoServico: a.oferta.id,
          conteudoQr: CheckinQr.conteudo(a.agendamento),
        );
      } on Object catch (e) {
        debugPrint('Check-in da demonstração não gravado: $e');
      }
    }
    await alerta?.alertar(
      id: (a.id % 100000000) * 10 + 8,
      titulo: tituloCheckinConfirmado,
      texto: textoCheckinConfirmado(a, _agora()),
    );
  }

  AgendamentoDetalhado _comChegada(AgendamentoDetalhado a, DateTime hora) =>
      AgendamentoDetalhado(
        agendamento: a.agendamento.copyWith(dataChegada: hora),
        horario: a.horario,
        servico: a.servico,
        oferta: a.oferta,
        profissional: a.profissional,
        paciente: a.paciente,
      );
}
