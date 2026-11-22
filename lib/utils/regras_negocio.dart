import '../models/enums.dart';

/// Regras de negócio com prazos, centralizadas para ficarem fáceis de
/// alterar. São usadas pelas telas (mostrar/esconder botões) e pelos
/// repositórios mock (validar a ação). As funções do Supabase
/// (supabase/schema.sql) aplicam as mesmas regras no banco.
class RegrasNegocio {
  RegrasNegocio._();

  /// O paciente só pode cancelar até X horas antes. (regra provisória)
  static const antecedenciaMinimaCancelamento = Duration(hours: 24);

  /// O paciente pode confirmar presença a partir de X horas antes.
  static const janelaConfirmacaoPresenca = Duration(hours: 48);

  static bool podeCancelar(
    StatusAgendamento status,
    DateTime inicio,
    DateTime agora,
  ) {
    final limite = inicio.subtract(antecedenciaMinimaCancelamento);
    return status.isAtivo && agora.isBefore(limite);
  }

  static bool podeConfirmarPresenca(
    StatusAgendamento status,
    DateTime inicio,
    DateTime agora,
  ) {
    final abertura = inicio.subtract(janelaConfirmacaoPresenca);
    return status == StatusAgendamento.agendado &&
        !agora.isBefore(abertura) &&
        agora.isBefore(inicio);
  }

  /// O prestador só marca "realizado" ou "falta" depois do horário começar.
  static bool podeRegistrarAtendimento(
    StatusAgendamento status,
    DateTime inicio,
    DateTime agora,
  ) {
    return status.isAtivo && !agora.isBefore(inicio);
  }

  /// O check-in por QR Code abre X tempo antes do atendimento...
  static const checkinAbreAntes = Duration(hours: 1);

  /// ...e fecha X tempo depois do início.
  static const checkinFechaDepois = Duration(minutes: 30);

  /// O paciente pode fazer check-in (o prestador lê o QR) dentro da janela,
  /// com o atendimento ainda ativo (agendado ou confirmado).
  static bool podeFazerCheckin(
    StatusAgendamento status,
    DateTime inicio,
    DateTime agora,
  ) {
    final abertura = inicio.subtract(checkinAbreAntes);
    final fechamento = inicio.add(checkinFechaDepois);
    return status.isAtivo &&
        !agora.isBefore(abertura) &&
        !agora.isAfter(fechamento);
  }
}
