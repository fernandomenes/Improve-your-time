import 'dart:io';

import 'package:flutter/material.dart';

import 'models.dart';
import 'repositories.dart';
import 'lista_metas_page.dart'; // 👈 import directo, sin alias

/// ------------------------- RootScreen + Splash motivacional -------------------------

class RootScreen extends StatefulWidget {
  final MetaRepository repository;
  final SettingsRepository settingsRepository;
  final List<MetaProyecto> initialMetas;

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final bool dailyReminderEnabled;
  final ValueChanged<bool> onDailyReminderChanged;
  final bool privacyMode;
  final ValueChanged<bool> onPrivacyModeChanged;

  final bool riskReminderEnabled;
  final TimeOfDay? riskReminderTime;
  final ValueChanged<bool> onRiskReminderChanged;
  final ValueChanged<TimeOfDay> onRiskReminderTimeChanged;

  // Resumen persistente + widgets
  final bool summaryNotificationEnabled;
  final bool widgetsEnabled;
  final ValueChanged<bool> onSummaryNotificationChanged;
  final ValueChanged<bool> onWidgetsEnabledChanged;

  // Para refrescar notificación cuando cambien metas
  final ValueChanged<List<MetaProyecto>> onMetasChanged;

  const RootScreen({
    super.key,
    required this.repository,
    required this.settingsRepository,
    required this.initialMetas,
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
    required this.widgetsEnabled,
    required this.onSummaryNotificationChanged,
    required this.onWidgetsEnabledChanged,
    required this.onMetasChanged,
  });

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  bool _loading = true;
  bool _showSplash = false;

  @override
  void initState() {
    super.initState();
    _decideInitialScreen();
  }

  Future<void> _decideInitialScreen() async {
    final alreadyShown =
        await widget.settingsRepository.hasShownSplashToday();
    setState(() {
      _loading = false;
      _showSplash = !alreadyShown;
    });
  }

  Future<void> _goToMain() async {
    await widget.settingsRepository.markSplashShownToday();
    setState(() {
      _showSplash = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_showSplash) {
      final metas = List<MetaProyecto>.from(widget.initialMetas);
      metas.sort(
        (a, b) => b.diasDesdeInicio.compareTo(a.diasDesdeInicio),
      );
      final MetaProyecto? destacada =
          metas.isNotEmpty ? metas.first : null;

      return MotivationalSplash(
        metaDestacada: destacada,
        privacyMode: widget.privacyMode,
        onContinue: _goToMain,
      );
    }

    // 👇 Aquí usamos directamente ListaMetasPage
    return ListaMetasPage(
      repository: widget.repository,
      initialMetas: widget.initialMetas,
      themeMode: widget.themeMode,
      onThemeChanged: widget.onThemeChanged,
      dailyReminderEnabled: widget.dailyReminderEnabled,
      onDailyReminderChanged: widget.onDailyReminderChanged,
      privacyMode: widget.privacyMode,
      onPrivacyModeChanged: widget.onPrivacyModeChanged,
      riskReminderEnabled: widget.riskReminderEnabled,
      riskReminderTime: widget.riskReminderTime,
      onRiskReminderChanged: widget.onRiskReminderChanged,
      onRiskReminderTimeChanged: widget.onRiskReminderTimeChanged,
      summaryNotificationEnabled: widget.summaryNotificationEnabled,
      widgetsEnabled: widget.widgetsEnabled,
      onSummaryNotificationChanged: widget.onSummaryNotificationChanged,
      onWidgetsEnabledChanged: widget.onWidgetsEnabledChanged,
      onMetasChanged: widget.onMetasChanged,
    );
  }
}

/// ------------------------- MotivationalSplash -------------------------

class MotivationalSplash extends StatelessWidget {
  final MetaProyecto? metaDestacada;
  final bool privacyMode;
  final VoidCallback onContinue;

  const MotivationalSplash({
    super.key,
    required this.metaDestacada,
    required this.privacyMode,
    required this.onContinue,
  });

  String _formatDias(int dias) {
    final sufijo = dias == 1 ? 'día' : 'días';
    return '$dias $sufijo';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget central;

    if (metaDestacada != null) {
      final meta = metaDestacada!;
      final diasStr = _formatDias(meta.diasDesdeInicio);

      String title;
      String subtitle;

      if (privacyMode) {
        title = 'Sigue avanzando hoy';
        subtitle = 'Llevas $diasStr desde que empezaste una de tus metas.';
      } else {
        title = 'Hoy es un buen día para "${meta.nombre}"';
        subtitle = 'Llevas $diasStr desde que iniciaste.';
      }

      Widget? imageWidget;
      if (meta.blasonPath != null &&
          meta.blasonPath!.isNotEmpty &&
          File(meta.blasonPath!).existsSync()) {
        imageWidget = ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.file(
            File(meta.blasonPath!),
            fit: BoxFit.cover,
            width: 160,
            height: 160,
          ),
        );
      } else if (meta.blasonAsset != null &&
          meta.blasonAsset!.isNotEmpty) {
        imageWidget = ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            meta.blasonAsset!,
            fit: BoxFit.cover,
            width: 160,
            height: 160,
          ),
        );
      }

      central = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (imageWidget != null) ...[
            imageWidget,
            const SizedBox(height: 16),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
          ),
          if (!privacyMode &&
              meta.descripcion != null &&
              meta.descripcion!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              meta.descripcion!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      );
    } else {
      central = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.flag, size: 72),
          const SizedBox(height: 16),
          Text(
            'Bienvenido a tu gestor de tiempo',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Crea tu primera meta y empieza a contar tus días.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primaryContainer.withOpacity(0.7),
              theme.colorScheme.surface,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(height: 8),
                  central,
                  Column(
                    children: [
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: onContinue,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Ir a mis metas'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: onContinue,
                        child: const Text('Saltar por hoy'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
