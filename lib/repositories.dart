import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// ------------------------- Repositorio de metas -------------------------

class MetaRepository {
  static const _storageKey = 'gestor_tiempo_metas_v1';

  Future<List<MetaProyecto>> loadMetas() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_storageKey);
    if (jsonStr == null || jsonStr.isEmpty) return [];

    final data = jsonDecode(jsonStr) as List<dynamic>;
    final metas = data
        .map((e) => MetaProyecto.fromMap(e as Map<String, dynamic>))
        .toList();

    // Mini-migración: asegurar que todas las metas tengan un id != 0.
    bool changed = false;
    final base = DateTime.now().millisecondsSinceEpoch;

    for (var i = 0; i < metas.length; i++) {
      final m = metas[i];
      if (m.id == 0) {
        metas[i] = MetaProyecto(
          id: base + i,
          nombre: m.nombre,
          tipo: m.tipo,
          fechaInicio: m.fechaInicio,
          fechaLimite: m.fechaLimite,
          descripcion: m.descripcion,
          blasonPath: m.blasonPath,
          blasonAsset: m.blasonAsset,
          registros: List<RegistroDiario>.from(m.registros),
        );
        changed = true;
      }
    }

    if (changed) {
      await saveMetas(metas);
    }

    return metas;
  }

  Future<void> saveMetas(List<MetaProyecto> metas) async {
    final prefs = await SharedPreferences.getInstance();
    final data = metas.map((m) => m.toMap()).toList();
    await prefs.setString(_storageKey, jsonEncode(data));
  }
}

/// ------------------------- Repositorio de ajustes -------------------------

class SettingsRepository {
  static const _themeKey = 'gestor_tiempo_theme_mode_v1';
  static const _dailyReminderKey = 'gestor_tiempo_daily_reminder_v1';
  static const _privacyModeKey = 'gestor_tiempo_privacy_mode_v1';

  // Recordatorios en horas sensibles
  static const _riskReminderEnabledKey =
      'gestor_tiempo_risk_reminder_enabled_v1';
  static const _riskReminderTimeKey =
      'gestor_tiempo_risk_reminder_time_v1';

  // Splash motivacional (una vez por día)
  static const _lastSplashDateKey =
      'gestor_tiempo_last_splash_date_v1';

  // Resumen persistente y widgets
  static const _summaryNotificationKey =
      'gestor_tiempo_summary_notification_v1';
  static const _widgetsEnabledKey =
      'gestor_tiempo_widgets_enabled_v1';

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_themeKey);
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    String value;
    switch (mode) {
      case ThemeMode.light:
        value = 'light';
        break;
      case ThemeMode.dark:
        value = 'dark';
        break;
      case ThemeMode.system:
        value = 'system';
        break;
    }
    await prefs.setString(_themeKey, value);
  }

  Future<bool> loadDailyReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_dailyReminderKey) ?? false;
  }

  Future<void> saveDailyReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dailyReminderKey, enabled);
  }

  Future<bool> loadPrivacyMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_privacyModeKey) ?? false;
  }

  Future<void> savePrivacyMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_privacyModeKey, enabled);
  }

  // ----------------- Recordatorios en horas sensibles -----------------

  Future<bool> loadRiskReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_riskReminderEnabledKey) ?? false;
  }

  Future<void> saveRiskReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_riskReminderEnabledKey, enabled);
  }

  Future<TimeOfDay?> loadRiskReminderHour() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_riskReminderTimeKey);
    if (value == null) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> saveRiskReminderHour(TimeOfDay? time) async {
    final prefs = await SharedPreferences.getInstance();
    if (time == null) {
      await prefs.remove(_riskReminderTimeKey);
      return;
    }
    final value =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    await prefs.setString(_riskReminderTimeKey, value);
  }

  // ----------------- Splash motivacional diario -----------------

  Future<bool> hasShownSplashToday() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_lastSplashDateKey);

    final now = DateTime.now();
    final todayStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    return last == todayStr;
  }

  Future<void> markSplashShownToday() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await prefs.setString(_lastSplashDateKey, todayStr);
  }

  // ----------------- Resumen persistente -----------------

  Future<bool> loadSummaryNotificationEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_summaryNotificationKey) ?? false;
  }

  Future<void> saveSummaryNotificationEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_summaryNotificationKey, enabled);
  }

  // ----------------- Widgets -----------------

  Future<bool> loadWidgetsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_widgetsEnabledKey) ?? false;
  }

  Future<void> saveWidgetsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_widgetsEnabledKey, enabled);
  }
}
