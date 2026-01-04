import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _dailyReminderId = 1001;
  static const int _riskReminderId = 1002;

  // Resumen general
  static const int _summaryNotificationId = 2001;

  // Notificaciones por meta (rango de IDs)
  static const int _perMetaBaseId = 3000;
  static const int _perMetaMax = 16; // máximo de metas con notificación

  // ----------------- TAP EN NOTIFICACIONES -----------------

  void Function(String?)? _onNotificationTap;
  String? _pendingPayload;

  /// El root (GestorTiempoApp) conecta aquí qué hacer cuando se toca una noti.
  set onNotificationTap(void Function(String?)? handler) {
    _onNotificationTap = handler;
    if (_pendingPayload != null && _onNotificationTap != null) {
      final payload = _pendingPayload;
      _pendingPayload = null;
      // Esperamos al primer frame para que el Navigator exista
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onNotificationTap?.call(payload);
      });
    }
  }

  void Function(String?)? get onNotificationTap => _onNotificationTap;

  // ---------------------------------------------------------

  bool get _supportsNotifications {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  Future<void> init() async {
    if (!_supportsNotifications) return;

    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(
      android: androidInit,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (_onNotificationTap != null) {
          _onNotificationTap!(payload);
        } else {
          // Si todavía no hay handler (app arrancando), lo guardamos
          _pendingPayload = payload;
        }
      },
    );

    final androidImpl =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    // Permiso de notificaciones (Android 13+)
    await androidImpl?.requestNotificationsPermission();
  }

  /// ----------------- Recordatorio diario simple -----------------

  Future<void> scheduleDailyRegisterReminder({
    required bool privacyMode,
  }) async {
    if (!_supportsNotifications) return;

    const androidDetails = AndroidNotificationDetails(
      'daily_register_channel',
      'Recordatorio diario',
      channelDescription: 'Recordatorio para registrar cómo te fue hoy.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    final body = privacyMode
        ? 'Toca para registrar tu día.'
        : '¿Cómo vas con tus metas hoy? Toca para escribirlo.';

    try {
      await _plugin.periodicallyShow(
        _dailyReminderId,
        'Registro diario',
        body,
        RepeatInterval.daily,
        notificationDetails,
        androidAllowWhileIdle: true,
      );
    } catch (e) {
      debugPrint(
        '[NotificationService] Error programando recordatorio diario: $e',
      );
      await _plugin.show(
        _dailyReminderId,
        'Registro diario',
        body,
        notificationDetails,
      );
    }
  }

  Future<void> cancelDailyRegisterReminder() async {
    if (!_supportsNotifications) return;
    await _plugin.cancel(_dailyReminderId);
  }

  /// ----------------- Recordatorio en hora sensible -----------------

  Future<void> scheduleRiskReminder(
    TimeOfDay time, {
    required bool privacyMode,
  }) async {
    if (!_supportsNotifications) return;

    const androidDetails = AndroidNotificationDetails(
      'risk_reminder_channel',
      'Horas sensibles',
      channelDescription:
          'Recordatorios en momentos del día donde suele haber más riesgo.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    final body = privacyMode
        ? 'Toma un momento para cuidar de ti.'
        : 'Este suele ser un momento delicado. ¿Cómo vas con tus metas?';

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    try {
      await _plugin.zonedSchedule(
        _riskReminderId,
        'Momento sensible',
        body,
        scheduled,
        notificationDetails,
        androidAllowWhileIdle: true,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.wallClockTime,
      );
    } catch (e) {
      debugPrint(
        '[NotificationService] Exact alarms no permitidas, no se programa recordatorio exacto: $e',
      );
    }
  }

  Future<void> cancelRiskReminders() async {
    if (!_supportsNotifications) return;
    await _plugin.cancel(_riskReminderId);
  }

  /// ----------------- Resumen persistente -----------------

  Future<void> showSummaryNotification({
    required List<MetaProyecto> metas,
    required bool privacyMode,
  }) async {
    if (!_supportsNotifications) return;

    if (metas.isEmpty) {
      await cancelSummaryNotification();
      return;
    }

    final sorted = List<MetaProyecto>.from(metas)
      ..sort((a, b) => b.diasDesdeInicio.compareTo(a.diasDesdeInicio));

    final top = sorted.take(4).toList();

    final lines = <String>[];
    for (var i = 0; i < top.length; i++) {
      final meta = top[i];
      final label = privacyMode ? 'Meta ${i + 1}' : meta.nombre;
      final dias = meta.diasDesdeInicio;
      final sufijo = dias == 1 ? 'día' : 'días';
      lines.add('$label — $dias $sufijo');
    }

    final style = InboxStyleInformation(
      lines,
      contentTitle: 'Tus metas hoy',
      summaryText:
          '${top.length} racha${top.length == 1 ? '' : 's'} activa${top.length == 1 ? '' : 's'}',
    );

    final androidDetails = AndroidNotificationDetails(
      'summary_channel',
      'Resumen de metas',
      channelDescription: 'Muestra un resumen de tus rachas.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      autoCancel: false,
      ongoing: false,
      showWhen: false,
      onlyAlertOnce: true,
      styleInformation: style,
      category: AndroidNotificationCategory.status,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    final collapsedBody = lines.join(' • ');

    await _plugin.show(
      _summaryNotificationId,
      'Mis metas',
      collapsedBody,
      notificationDetails,
    );
  }

  Future<void> cancelSummaryNotification() async {
    if (!_supportsNotifications) return;
    await _plugin.cancel(_summaryNotificationId);
  }

  /// ----------------- Notificaciones por meta -----------------
  ///
  /// Aquí añadimos payload `meta:<id>` para poder abrir esa meta concreta.

  Future<void> showPerMetaNotifications({
    required List<MetaProyecto> metas,
    required bool privacyMode,
  }) async {
    if (!_supportsNotifications) return;

    await cancelPerMetaNotifications();

    if (metas.isEmpty) return;

    final sorted = List<MetaProyecto>.from(metas)
      ..sort((a, b) => b.diasDesdeInicio.compareTo(a.diasDesdeInicio));

    final top = sorted.take(_perMetaMax).toList();

    var currentId = _perMetaBaseId;

    for (var i = 0; i < top.length; i++) {
      final meta = top[i];
      final dias = meta.diasDesdeInicio;
      final sufijo = dias == 1 ? 'día' : 'días';

      final title = privacyMode ? 'Meta ${i + 1}' : meta.nombre;
      final body = 'Días desde el inicio: $dias $sufijo';

      final androidDetails = AndroidNotificationDetails(
        'per_meta_channel',
        'Detalle por meta',
        channelDescription:
            'Una notificación por meta con los días transcurridos desde el inicio.',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        autoCancel: false,
        ongoing: false,
        showWhen: false,
        onlyAlertOnce: true,
        category: AndroidNotificationCategory.status,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
      );

      await _plugin.show(
        currentId,
        title,
        body,
        notificationDetails,
        payload: 'meta:${meta.id}', // 👈 clave para abrir la meta
      );

      currentId++;
    }
  }

  Future<void> cancelPerMetaNotifications() async {
    if (!_supportsNotifications) return;

    for (var i = 0; i < _perMetaMax; i++) {
      await _plugin.cancel(_perMetaBaseId + i);
    }
  }
}
