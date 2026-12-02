import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_dados;
import 'package:timezone/timezone.dart' as tz;

import '../theme/app_colors.dart';
import '../utils/lembretes_agendamento.dart';

/// Parte 3: lembretes de consulta como notificações do próprio celular
/// (sem servidor). É uma interface para os testes usarem uma versão falsa.
abstract interface class Lembretes {
  /// Troca todos os lembretes agendados pelos da lista.
  Future<void> reagendar(List<LembreteAgendado> lembretes);

  /// Remove todos os lembretes (ex.: ao sair da conta).
  Future<void> cancelarTodos();
}

/// Alerta que toca na hora (som e vibração do Vitta), sem esperar horário:
/// paciente chegou (para o prestador) e check-in confirmado (para o
/// paciente). É uma interface para os testes usarem uma versão falsa.
abstract interface class AlertaImediato {
  /// Pede a permissão de notificações (Android 13+), se ainda não pediu.
  Future<void> pedirPermissao();

  /// Mostra a notificação agora.
  Future<void> alertar({
    required int id,
    required String titulo,
    required String texto,
  });
}

/// Implementação real, com o pacote flutter_local_notifications.
///
/// Usa agendamento aproximado (o Android pode atrasar alguns minutos para
/// economizar bateria), que dispensa a permissão de alarmes exatos.
class LembretesNotificacoes implements Lembretes, AlertaImediato {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _pronto = false;
  bool _pediuPermissao = false;

  /// Demonstração: com --dart-define=LEMBRETE_TESTE=true, agenda também um
  /// lembrete de teste para 1 minuto depois de a agenda ser carregada.
  static const _modoTeste = bool.fromEnvironment('LEMBRETE_TESTE');
  DateTime? _horaTeste;

  /// Canal dos alertas do Vitta: som próprio (res/raw/alerta_vitta.wav) e
  /// vibração. O Android guarda as configurações do canal na primeira vez
  /// que ele é criado; por isso este canal tem um id novo
  /// ('lembretes_atendimento' era o canal antigo, sem som próprio).
  static final _detalhes = NotificationDetails(
    android: AndroidNotificationDetails(
      'alertas_vitta',
      'Alertas de atendimento',
      channelDescription:
          'Lembretes do atendimento, chegada do paciente e check-in '
          'confirmado, com o som e a vibração do Vitta.',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('alerta_vitta'),
      enableVibration: true,
      // Espera, vibra, pausa, vibra (milissegundos): dois toques curtos.
      vibrationPattern: Int64List.fromList([0, 350, 200, 350]),
      // Ícone próprio: só a silhueta do batimento (o Android pinta de
      // branco na barra de status) e o verde do vitta no círculo.
      icon: 'ic_notificacao',
      color: AppColors.verde,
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
  Future<void> pedirPermissao() async {
    if (!_pronto || _pediuPermissao) return;
    _pediuPermissao = true;
    try {
      // Android 13+: pede permissão para mostrar notificações.
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    } on Object catch (e) {
      debugPrint('Não foi possível pedir a permissão de notificações: $e');
    }
  }

  @override
  Future<void> alertar({
    required int id,
    required String titulo,
    required String texto,
  }) async {
    if (!_pronto) return;
    try {
      await pedirPermissao();
      await _plugin.show(
        id: id,
        title: titulo,
        body: texto,
        notificationDetails: _detalhes,
      );
    } on Object catch (e) {
      debugPrint('Não foi possível mostrar o alerta: $e');
    }
  }

  @override
  Future<void> reagendar(List<LembreteAgendado> lembretes) async {
    if (!_pronto) return;
    try {
      await pedirPermissao();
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
              texto: 'Teste: os lembretes do Vitta estão funcionando.',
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
      // cancelAll tira também os alertas já mostrados na barra de
      // notificações (têm dados do paciente), e não só os agendados.
      await _plugin.cancelAll();
    } on Object catch (e) {
      debugPrint('Não foi possível cancelar os lembretes: $e');
    }
  }
}
