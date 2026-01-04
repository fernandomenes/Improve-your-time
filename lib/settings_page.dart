import 'package:flutter/material.dart';

/// ------------------------- Pantalla de ajustes -------------------------

class SettingsPage extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  // Preferencia de recordatorio diario (aunque ya no programamos notificaciones)
  final bool dailyReminderEnabled;
  final ValueChanged<bool> onDailyReminderChanged;

  final bool privacyMode;
  final ValueChanged<bool> onPrivacyModeChanged;

  // Recordatorios en horas sensibles
  final bool riskReminderEnabled;
  final TimeOfDay? riskReminderTime;
  final ValueChanged<bool> onRiskReminderChanged;
  final ValueChanged<TimeOfDay> onRiskReminderTimeChanged;

  // Resumen persistente + widgets
  final bool summaryNotificationEnabled;
  final ValueChanged<bool> onSummaryNotificationChanged;
  final bool widgetsEnabled;
  final ValueChanged<bool> onWidgetsEnabledChanged;

  const SettingsPage({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
    required this.dailyReminderEnabled,
    required this.onDailyReminderChanged,
    required this.privacyMode,
    required this.onPrivacyModeChanged,
    required this.riskReminderEnabled,
    required this.riskReminderTime,
    required this.onRiskReminderChanged,
    required this.onRiskReminderTimeChanged,
    required this.summaryNotificationEnabled,
    required this.onSummaryNotificationChanged,
    required this.widgetsEnabled,
    required this.onWidgetsEnabledChanged,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late ThemeMode _currentMode;
  late bool _dailyReminderEnabled;
  late bool _privacyMode;

  late bool _riskReminderEnabled;
  TimeOfDay? _riskReminderTime;

  // Resumen + widgets
  late bool _summaryNotificationEnabled;
  late bool _widgetsEnabled;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.themeMode;
    _dailyReminderEnabled = widget.dailyReminderEnabled;
    _privacyMode = widget.privacyMode;
    _riskReminderEnabled = widget.riskReminderEnabled;
    _riskReminderTime = widget.riskReminderTime;
    _summaryNotificationEnabled = widget.summaryNotificationEnabled;
    _widgetsEnabled = widget.widgetsEnabled;
  }

  void _changeMode(ThemeMode mode) {
    setState(() {
      _currentMode = mode;
    });
    widget.onThemeChanged(mode);
  }

  void _changeDailyReminder(bool value) {
    setState(() {
      _dailyReminderEnabled = value;
    });
    // Esto solo guarda la preferencia; en main.dart ya NO se programa
    // ninguna notificación diaria nueva.
    widget.onDailyReminderChanged(value);
  }

  void _changePrivacyMode(bool value) {
    setState(() {
      _privacyMode = value;
    });
    widget.onPrivacyModeChanged(value);
  }

  void _changeSummaryNotification(bool value) {
    setState(() {
      _summaryNotificationEnabled = value;
    });
    widget.onSummaryNotificationChanged(value);
  }

  void _changeWidgetsEnabled(bool value) {
    setState(() {
      _widgetsEnabled = value;
    });
    widget.onWidgetsEnabledChanged(value);
  }

  String _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return 'Sin definir';
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _pickRiskReminderTime() async {
    final initial = _riskReminderTime ?? TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null) {
      setState(() {
        _riskReminderTime = picked;
      });
      widget.onRiskReminderTimeChanged(picked);
    }
  }

  Future<void> _changeRiskReminderEnabled(bool value) async {
    if (value && _riskReminderTime == null) {
      // Si se activa pero no hay hora, pedimos primero la hora
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (picked == null) {
        return;
      }
      setState(() {
        _riskReminderTime = picked;
        _riskReminderEnabled = true;
      });
      widget.onRiskReminderTimeChanged(picked);
      widget.onRiskReminderChanged(true);
    } else {
      setState(() {
        _riskReminderEnabled = value;
      });
      widget.onRiskReminderChanged(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes'),
      ),
      body: ListView(
        children: [
          const ListTile(
            title: Text(
              'Apariencia',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Elige cómo se ve la app'),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Usar tema del sistema'),
            subtitle:
                const Text('Cambiará según tu configuración del dispositivo'),
            value: ThemeMode.system,
            groupValue: _currentMode,
            onChanged: (mode) {
              if (mode != null) _changeMode(mode);
            },
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Modo claro'),
            value: ThemeMode.light,
            groupValue: _currentMode,
            onChanged: (mode) {
              if (mode != null) _changeMode(mode);
            },
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Modo oscuro'),
            value: ThemeMode.dark,
            groupValue: _currentMode,
            onChanged: (mode) {
              if (mode != null) _changeMode(mode);
            },
          ),
          const Divider(),
          const ListTile(
            title: Text(
              'Notificaciones',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Recordatorios y visibilidad de tus rachas.',
            ),
          ),

          // 🔔 Preferencia de recordatorio diario (NO genera notificaciones nuevas)
          SwitchListTile(
            title: const Text('Recordatorio diario para registrar el día'),
            subtitle: const Text(
              'Por ahora esta opción solo guarda la preferencia.\n'
              'Las notificaciones diarias están desactivadas en la app.',
            ),
            value: _dailyReminderEnabled,
            onChanged: _changeDailyReminder,
          ),

          SwitchListTile(
            title: const Text('Resumen persistente de metas'),
            subtitle: const Text(
              'Muestra notificaciones fijas con tus rachas en la barra '
              'de notificaciones y pantalla de bloqueo.',
            ),
            value: _summaryNotificationEnabled,
            onChanged: _changeSummaryNotification,
          ),
          SwitchListTile(
            title: const Text('Recordatorios en horas sensibles'),
            subtitle: const Text(
              'Por ejemplo, tarde-noche o fines de semana, cuando suele haber más riesgo.',
            ),
            value: _riskReminderEnabled,
            onChanged: (value) => _changeRiskReminderEnabled(value),
          ),
          ListTile(
            enabled: _riskReminderEnabled,
            title: const Text('Hora del recordatorio sensible'),
            subtitle: Text(
              _formatTimeOfDay(_riskReminderTime),
            ),
            trailing: TextButton(
              onPressed: _riskReminderEnabled ? _pickRiskReminderTime : null,
              child: const Text('Cambiar'),
            ),
          ),
          const Divider(),
          const ListTile(
            title: Text(
              'Privacidad',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          SwitchListTile(
            title: const Text('Modo privado'),
            subtitle: const Text(
              'Oculta nombres y descripciones de las metas en la lista principal. '
              'Las notificaciones usan mensajes neutros.',
            ),
            value: _privacyMode,
            onChanged: _changePrivacyMode,
          ),
          const Divider(),
          const ListTile(
            title: Text(
              'Widgets',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Permite añadir widgets con tus metas en la pantalla de inicio '
              '(cuando estén disponibles en tu dispositivo).',
            ),
          ),
          SwitchListTile(
            title: const Text('Permitir widgets con metas'),
            subtitle: const Text(
              'Activa esta opción si quieres usar widgets con tus contadores y blasones.',
            ),
            value: _widgetsEnabled,
            onChanged: _changeWidgetsEnabled,
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Más adelante aquí agregaremos bloqueo por PIN o huella y otros ajustes avanzados.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
