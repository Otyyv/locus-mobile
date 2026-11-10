import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_dados;
import 'package:timezone/timezone.dart' as tz;

import '../utils/lembretes_agendamento.dart';

/// Parte 3: lembretes de consulta como notificações do próprio celular
/// (sem servidor). É uma interface para os testes usarem uma versão falsa.
abstract interface class Lembretes {
  /// Troca todos os lembretes agendados pelos da lista.
  Future<void> reagendar(List<LembreteAgendado> lembretes);

  /// Remove todos os lembretes (ex.: ao sair da conta).
  Future<void> cancelarTodos();
}

/// Implementação real, com o pacote flutter_local_notifications.
///
/// Usa agendamento aproximado (o Android pode atrasar alguns minutos para
/// economizar bateria), que dispensa a permissão de alarmes exatos.
class LembretesNotificacoes implements Lembretes {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _pronto = false;
  bool _pediuPermissao = false;

  /// Demonstração: com --dart-define=LEMBRETE_TESTE=true, agenda também um
  /// lembrete de teste para 1 minuto depois de a agenda ser carregada.
  static const _modoTeste = bool.fromEnvironment('LEMBRETE_TESTE');
  DateTime? _horaTeste;

  static const _detalhes = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembretes_atendimento',
      'Lembretes de atendimento',
      channelDescription:
          'Avisos de confirmação de presença e da véspera do atendimento.',
      importance: Importance.high,
      priority: Priority.high,
      // Ícone próprio: só a silhueta do pino (o Android pinta de branco
      // na barra de status) e o verde do Locus no círculo da notificação.
      icon: 'ic_notificacao',
      color: Color(0xFF94FB6B),
    ),
  );

  /// Chamado uma vez, na abertura do app.
  Future<void> iniciar() async {
    try {
      tz_dados.initializeTimeZones();
      // As clínicas-escola ficam em Recife.
      tz.setLocalLocation(tz.getLocation('America/Recife'));
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notificacao'),
        ),
      );
      _pronto = true;
    } on Object catch (e) {
      // Sem lembretes o app continua funcionando normalmente.
      debugPrint('Lembretes indisponíveis: $e');
    }
  }

  @override
  Future<void> reagendar(List<LembreteAgendado> lembretes) async {
    if (!_pronto) return;
    try {
      if (!_pediuPermissao) {
        _pediuPermissao = true;
        // Android 13+: pede permissão para mostrar notificações.
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      }
      await _plugin.cancelAllPendingNotifications();
      final todos = [...lembretes];
      if (_modoTeste) {
        _horaTeste ??= DateTime.now().add(const Duration(minutes: 1));
        if (_horaTeste!.isAfter(DateTime.now())) {
          todos.add(
            LembreteAgendado(
              id: 1,
              quando: _horaTeste!,
              titulo: tituloLembrete,
              texto: 'Teste: os lembretes do Locus estão funcionando.',
            ),
          );
        }
      }
      for (final l in todos) {
        await _plugin.zonedSchedule(
          id: l.id,
          scheduledDate: tz.TZDateTime.from(l.quando, tz.local),
          notificationDetails: _detalhes,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: l.titulo,
          body: l.texto,
        );
      }
    } on Object catch (e) {
      debugPrint('Não foi possível agendar os lembretes: $e');
    }
  }

  @override
  Future<void> cancelarTodos() async {
    if (!_pronto) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } on Object catch (e) {
      debugPrint('Não foi possível cancelar os lembretes: $e');
    }
  }
}
