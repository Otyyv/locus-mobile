import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/monitor_alertas.dart';
import 'checkin_repository.dart';

/// Check-in por QR Code (Parte 4) + alerta para o paciente.
///
/// Não muda nada no check-in: depois que o check-in dá certo, só manda a
/// mensagem "check-in confirmado" para o celular do paciente
/// (MonitorAlertas). Se a mensagem não sair, o check-in continua valendo.
class CheckinComAlerta implements CheckinRepository {
  CheckinComAlerta(this._interno, this._monitor);

  final CheckinRepository _interno;
  final MonitorAlertas _monitor;

  @override
  Future<ResultadoCheckin> registrar({
    required int idInstituicaoServico,
    required String conteudoQr,
  }) async {
    final resultado = await _interno.registrar(
      idInstituicaoServico: idInstituicaoServico,
      conteudoQr: conteudoQr,
    );
    if (!resultado.jaTinhaFeito) {
      unawaited(
        _monitor.avisarCheckin(resultado.atendimento).catchError((Object e) {
          debugPrint('Alerta de check-in não enviado: $e');
        }),
      );
    }
    return resultado;
  }
}
