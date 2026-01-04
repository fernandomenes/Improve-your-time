import 'package:flutter/material.dart';

/// Formato simple: dd/mm/aaaa
String formatearFecha(DateTime fecha) {
  final dd = fecha.day.toString().padLeft(2, '0');
  final mm = fecha.month.toString().padLeft(2, '0');
  final aaaa = fecha.year.toString();
  return '$dd/$mm/$aaaa';
}

/// ------------------------- Estados de día -------------------------

enum DiaEstado {
  productivo,
  recaida,
  descanso,
  neutro,
}

String labelDiaEstado(DiaEstado e) {
  switch (e) {
    case DiaEstado.productivo:
      return 'Día productivo';
    case DiaEstado.recaida:
      return 'Recaída';
    case DiaEstado.descanso:
      return 'Descanso';
    case DiaEstado.neutro:
      return 'Sin registro';
  }
}

IconData iconDiaEstado(DiaEstado e) {
  switch (e) {
    case DiaEstado.productivo:
      return Icons.check_circle;
    case DiaEstado.recaida:
      return Icons.warning;
    case DiaEstado.descanso:
      return Icons.bedtime;
    case DiaEstado.neutro:
      return Icons.circle_outlined;
  }
}

Color colorDiaEstado(DiaEstado e, ThemeData theme) {
  switch (e) {
    case DiaEstado.productivo:
      return theme.colorScheme.primary;
    case DiaEstado.recaida:
      return Colors.redAccent;
    case DiaEstado.descanso:
      return Colors.blueGrey;
    case DiaEstado.neutro:
      return theme.disabledColor;
  }
}

/// ------------------------- Registro diario -------------------------

class RegistroDiario {
  final DateTime fecha;
  final DiaEstado estado;
  final String? nota;

  RegistroDiario({
    required this.fecha,
    required this.estado,
    this.nota,
  });

  Map<String, dynamic> toMap() {
    return {
      'fecha': fecha.toIso8601String(),
      'estado': estado.name,
      'nota': nota,
    };
  }

  factory RegistroDiario.fromMap(Map<String, dynamic> map) {
    final estadoStr = map['estado'] as String? ?? DiaEstado.neutro.name;
    final estado = DiaEstado.values.firstWhere(
      (e) => e.name == estadoStr,
      orElse: () => DiaEstado.neutro,
    );

    return RegistroDiario(
      fecha: DateTime.parse(map['fecha'] as String),
      estado: estado,
      nota: map['nota'] as String?,
    );
  }
}

/// ------------------------- Meta / Proyecto -------------------------

class MetaProyecto {
  /// ID estable para usarlo en notificaciones por meta
  int id;

  String nombre;
  String tipo; // Dejar hábito, Crear hábito, Emprendimiento
  DateTime fechaInicio;
  DateTime? fechaLimite; // internamente, "fecha objetivo"
  String? descripcion;
  String? blasonPath; // imagen elegida desde galería / archivo local
  String? blasonAsset; // icono predefinido (asset de la app)
  final List<RegistroDiario> registros;

  MetaProyecto({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.fechaInicio,
    this.fechaLimite,
    this.descripcion,
    this.blasonPath,
    this.blasonAsset,
    List<RegistroDiario>? registros,
  }) : registros = registros ?? [];

  int get diasDesdeInicio {
    final hoy = DateTime.now();
    final soloInicio =
        DateTime(fechaInicio.year, fechaInicio.month, fechaInicio.day);
    final soloHoy = DateTime(hoy.year, hoy.month, hoy.day);
    final diff = soloHoy.difference(soloInicio).inDays;
    return diff < 0 ? 0 : diff;
  }

  int? get diasHastaFechaLimite {
    if (fechaLimite == null) return null;
    final hoy = DateTime.now();
    final soloHoy = DateTime(hoy.year, hoy.month, hoy.day);
    final lim = fechaLimite!;
    final soloLim = DateTime(lim.year, lim.month, lim.day);
    return soloLim.difference(soloHoy).inDays;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'tipo': tipo,
      'fechaInicio': fechaInicio.toIso8601String(),
      'fechaLimite': fechaLimite?.toIso8601String(),
      'descripcion': descripcion,
      'blasonPath': blasonPath,
      'blasonAsset': blasonAsset,
      'registros': registros.map((r) => r.toMap()).toList(),
    };
  }

  factory MetaProyecto.fromMap(Map<String, dynamic> map) {
    // Leer ID si existe, si no, generar uno determinista
    final rawId = map['id'];
    int id;
    if (rawId is int) {
      id = rawId;
    } else if (rawId is String) {
      id = int.tryParse(rawId) ?? _fallbackId(map);
    } else {
      id = _fallbackId(map);
    }

    final registrosList = (map['registros'] as List<dynamic>? ?? [])
        .map((e) => RegistroDiario.fromMap(e as Map<String, dynamic>))
        .toList();

    return MetaProyecto(
      id: id,
      nombre: map['nombre'] as String,
      tipo: map['tipo'] as String,
      fechaInicio: DateTime.parse(map['fechaInicio'] as String),
      fechaLimite: map['fechaLimite'] != null
          ? DateTime.parse(map['fechaLimite'] as String)
          : null,
      descripcion: map['descripcion'] as String?,
      blasonPath: map['blasonPath'] as String?,
      blasonAsset: map['blasonAsset'] as String?,
      registros: registrosList,
    );
  }

  /// Para metas guardadas antiguas que no tenían `id`
  static int _fallbackId(Map<String, dynamic> map) {
    final nombre = map['nombre'] as String? ?? '';
    final fechaStr = map['fechaInicio'] as String? ??
        DateTime.now().toIso8601String();
    final fecha = DateTime.tryParse(fechaStr) ?? DateTime.now();

    int acc = fecha.millisecondsSinceEpoch & 0x7fffffff;
    for (final code in nombre.codeUnits) {
      acc = (acc * 31 + code) & 0x7fffffff;
    }
    return acc;
  }
}
