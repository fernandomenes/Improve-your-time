import 'package:flutter/material.dart';

import 'models.dart';
import 'repositories.dart';
import 'notification_service.dart' as notif; // alias
import 'lista_metas_page.dart';
import 'detalle_meta_page.dart';

/// Navigator global para poder navegar desde el callback de notificaciones
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final metaRepository = MetaRepository();
  final settingsRepository = SettingsRepository();
  final notif.NotificationService notificationService =
      notif.NotificationService();

  await notificationService.init();

  // Cargamos estado inicial
  final metas = await metaRepository.loadMetas();
  final themeMode = await settingsRepository.loadThemeMode();
  final dailyReminderEnabled =
      await settingsRepository.loadDailyReminderEnabled();
  final privacyMode = await settingsRepository.loadPrivacyMode();

  final riskReminderEnabled =
      await settingsRepository.loadRiskReminderEnabled();
  final riskReminderTime =
      await settingsRepository.loadRiskReminderHour();

  // Resumen persistente y widgets
  final summaryNotificationEnabled =
      await settingsRepository.loadSummaryNotificationEnabled();
  final widgetsEnabled =
      await settingsRepository.loadWidgetsEnabled();

  // REGISTRO DIARIO: ya no lo usamos nunca
  await notificationService.cancelDailyRegisterReminder();

  // Recordatorio en horas sensibles
  if (riskReminderEnabled && riskReminderTime != null) {
    await notificationService.scheduleRiskReminder(
      riskReminderTime,
      privacyMode: privacyMode,
    );
  } else {
    await notificationService.cancelRiskReminders();
  }

  // Resumen persistente = solo notificaciones por meta
  if (summaryNotificationEnabled) {
    await notificationService.showPerMetaNotifications(
      metas: metas,
      privacyMode: privacyMode,
    );
    // Por si quedó alguna vieja de resumen general
    await notificationService.cancelSummaryNotification();
  } else {
    await notificationService.cancelPerMetaNotifications();
    await notificationService.cancelSummaryNotification();
  }

  runApp(
    GestorTiempoApp(
      repository: metaRepository,
      settingsRepository: settingsRepository,
      notificationService: notificationService,
      initialMetas: metas,
      initialThemeMode: themeMode,
      initialDailyReminderEnabled: dailyReminderEnabled,
      initialPrivacyMode: privacyMode,
      initialRiskReminderEnabled: riskReminderEnabled,
      initialRiskReminderTime: riskReminderTime,
      initialSummaryNotificationEnabled: summaryNotificationEnabled,
      initialWidgetsEnabled: widgetsEnabled,
    ),
  );
}

/// ------------------------- App raíz -------------------------

class GestorTiempoApp extends StatefulWidget {
  final MetaRepository repository;
  final SettingsRepository settingsRepository;

  final notif.NotificationService notificationService;

  final List<MetaProyecto> initialMetas;
  final ThemeMode initialThemeMode;
  final bool initialDailyReminderEnabled;
  final bool initialPrivacyMode;

  // Recordatorios en horas sensibles
  final bool initialRiskReminderEnabled;
  final TimeOfDay? initialRiskReminderTime;

  // Resumen persistente + widgets
  final bool initialSummaryNotificationEnabled;
  final bool initialWidgetsEnabled;

  const GestorTiempoApp({
    super.key,
    required this.repository,
    required this.settingsRepository,
    required this.notificationService,
    required this.initialMetas,
    required this.initialThemeMode,
    required this.initialDailyReminderEnabled,
    required this.initialPrivacyMode,
    required this.initialRiskReminderEnabled,
    required this.initialRiskReminderTime,
    required this.initialSummaryNotificationEnabled,
    required this.initialWidgetsEnabled,
  });

  @override
  State<GestorTiempoApp> createState() => _GestorTiempoAppState();
}

class _GestorTiempoAppState extends State<GestorTiempoApp> {
  late ThemeMode _themeMode;
  late bool _dailyReminderEnabled;
  late bool _privacyMode;

  // Recordatorios en horas sensibles
  late bool _riskReminderEnabled;
  TimeOfDay? _riskReminderTime;

  // Resumen persistente + widgets
  late bool _summaryNotificationEnabled;
  late bool _widgetsEnabled;

  // Snapshot de metas para refrescar notificaciones y abrir desde noti
  late List<MetaProyecto> _metasSnapshot;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
    _dailyReminderEnabled = widget.initialDailyReminderEnabled;
    _privacyMode = widget.initialPrivacyMode;

    _riskReminderEnabled = widget.initialRiskReminderEnabled;
    _riskReminderTime = widget.initialRiskReminderTime;

    _summaryNotificationEnabled = widget.initialSummaryNotificationEnabled;
    _widgetsEnabled = widget.initialWidgetsEnabled;

    _metasSnapshot = List<MetaProyecto>.from(widget.initialMetas);

    // Conectamos el tap de las notificaciones al manejador local
    widget.notificationService.onNotificationTap = _handleNotificationTap;
  }

  Future<void> _handleThemeChanged(ThemeMode mode) async {
    setState(() {
      _themeMode = mode;
    });
    await widget.settingsRepository.saveThemeMode(mode);
  }

  /// Ya no programamos notificación de registro diario (solo guardamos preferencia).
  Future<void> _handleDailyReminderChanged(bool enabled) async {
    setState(() {
      _dailyReminderEnabled = enabled;
    });
    await widget.settingsRepository.saveDailyReminderEnabled(enabled);

    if (!enabled) {
      await widget.notificationService.cancelDailyRegisterReminder();
    }
  }

  Future<void> _handlePrivacyModeChanged(bool value) async {
    setState(() {
      _privacyMode = value;
    });
    await widget.settingsRepository.savePrivacyMode(value);

    if (_riskReminderEnabled && _riskReminderTime != null) {
      await widget.notificationService.scheduleRiskReminder(
        _riskReminderTime!,
        privacyMode: _privacyMode,
      );
    }
    if (_summaryNotificationEnabled) {
      await widget.notificationService.showPerMetaNotifications(
        metas: _metasSnapshot,
        privacyMode: _privacyMode,
      );
    }
  }

  // ----------------- Recordatorios en horas sensibles -----------------

  Future<void> _handleRiskReminderChanged(bool enabled) async {
    setState(() {
      _riskReminderEnabled = enabled;
    });
    await widget.settingsRepository.saveRiskReminderEnabled(enabled);

    if (!enabled) {
      await widget.notificationService.cancelRiskReminders();
    } else if (_riskReminderTime != null) {
      await widget.notificationService.scheduleRiskReminder(
        _riskReminderTime!,
        privacyMode: _privacyMode,
      );
    }
  }

  Future<void> _handleRiskReminderTimeChanged(TimeOfDay time) async {
    setState(() {
      _riskReminderTime = time;
    });
    await widget.settingsRepository.saveRiskReminderHour(time);

    if (_riskReminderEnabled) {
      await widget.notificationService.scheduleRiskReminder(
        time,
        privacyMode: _privacyMode,
      );
    }
  }

  // ----------------- Resumen persistente (solo por-meta) -----------------

  Future<void> _handleSummaryNotificationChanged(bool enabled) async {
    setState(() {
      _summaryNotificationEnabled = enabled;
    });
    await widget.settingsRepository.saveSummaryNotificationEnabled(enabled);

    if (enabled) {
      await widget.notificationService.showPerMetaNotifications(
        metas: _metasSnapshot,
        privacyMode: _privacyMode,
      );
    } else {
      await widget.notificationService.cancelPerMetaNotifications();
      await widget.notificationService.cancelSummaryNotification();
    }
  }

  // ----------------- Widgets -----------------

  Future<void> _handleWidgetsEnabledChanged(bool enabled) async {
    setState(() {
      _widgetsEnabled = enabled;
    });
    await widget.settingsRepository.saveWidgetsEnabled(enabled);
  }

  // ----------------- Actualizar snapshot de metas -----------------

  void _handleMetasChanged(List<MetaProyecto> metas) {
    _metasSnapshot = List<MetaProyecto>.from(metas);

    if (_summaryNotificationEnabled) {
      widget.notificationService.showPerMetaNotifications(
        metas: _metasSnapshot,
        privacyMode: _privacyMode,
      );
    }
  }

  MetaProyecto? _findMetaById(int id) {
    try {
      return _metasSnapshot.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Manejador del tap en la notificación (payload viene de NotificationService)
  void _handleNotificationTap(String? payload) {
    if (payload == null) return;
    if (!payload.startsWith('meta:')) return;

    final idStr = payload.substring('meta:'.length);
    final id = int.tryParse(idStr);
    if (id == null) return;

    final meta = _findMetaById(id);
    if (meta == null) return;

    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (context) => DetalleMetaPage(
          meta: meta,
          onMetaChanged: () async {
            // Guardar cambios y refrescar notificaciones
            await widget.repository.saveMetas(_metasSnapshot);
            if (_summaryNotificationEnabled) {
              await widget.notificationService.showPerMetaNotifications(
                metas: _metasSnapshot,
                privacyMode: _privacyMode,
              );
            }
            setState(() {});
          },
          themeMode: _themeMode,
          onThemeChanged: _handleThemeChanged,
          dailyReminderEnabled: _dailyReminderEnabled,
          onDailyReminderChanged: _handleDailyReminderChanged,
          privacyMode: _privacyMode,
          onPrivacyModeChanged: _handlePrivacyModeChanged,
          riskReminderEnabled: _riskReminderEnabled,
          riskReminderTime: _riskReminderTime,
          onRiskReminderChanged: _handleRiskReminderChanged,
          onRiskReminderTimeChanged: _handleRiskReminderTimeChanged,
          summaryNotificationEnabled: _summaryNotificationEnabled,
          widgetsEnabled: _widgetsEnabled,
          onSummaryNotificationChanged: _handleSummaryNotificationChanged,
          onWidgetsEnabledChanged: _handleWidgetsEnabledChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Improve your time',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      themeMode: _themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: ListaMetasPage(
        repository: widget.repository,
        initialMetas: widget.initialMetas,
        themeMode: _themeMode,
        onThemeChanged: _handleThemeChanged,
        dailyReminderEnabled: _dailyReminderEnabled,
        onDailyReminderChanged: _handleDailyReminderChanged,
        privacyMode: _privacyMode,
        onPrivacyModeChanged: _handlePrivacyModeChanged,
        riskReminderEnabled: _riskReminderEnabled,
        riskReminderTime: _riskReminderTime,
        onRiskReminderChanged: _handleRiskReminderChanged,
        onRiskReminderTimeChanged: _handleRiskReminderTimeChanged,
        summaryNotificationEnabled: _summaryNotificationEnabled,
        widgetsEnabled: _widgetsEnabled,
        onSummaryNotificationChanged: _handleSummaryNotificationChanged,
        onWidgetsEnabledChanged: _handleWidgetsEnabledChanged,
        onMetasChanged: _handleMetasChanged,
      ),
    );
  }
}
