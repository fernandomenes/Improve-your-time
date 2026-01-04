import 'dart:io';

import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:image_picker/image_picker.dart';

import 'models.dart';
import 'settings_page.dart';

/// ------------------------- Detalle de meta -------------------------

class DetalleMetaPage extends StatefulWidget {
  final MetaProyecto meta;
  final VoidCallback? onMetaChanged;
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

  const DetalleMetaPage({
    super.key,
    required this.meta,
    this.onMetaChanged,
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
  });

  @override
  State<DetalleMetaPage> createState() => _DetalleMetaPageState();
}

class _DetalleMetaPageState extends State<DetalleMetaPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  late DateTime _focusedDay;
  DateTime? _selectedDay;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime.now();
    _selectedDay = _focusedDay;
  }

  RegistroDiario? _registroParaDia(DateTime day) {
    for (final r in widget.meta.registros) {
      if (isSameDay(r.fecha, day)) {
        return r;
      }
    }
    return null;
  }

  List<RegistroDiario> _registrosOrdenadosDesc() {
    final lista = List<RegistroDiario>.from(widget.meta.registros);
    lista.sort((a, b) => b.fecha.compareTo(a.fecha));
    return lista;
  }

  Future<void> _abrirRegistroDia(DateTime dia) async {
    final existente = _registroParaDia(dia);
    final bool esHoy = isSameDay(dia, DateTime.now());

    final resultado = await showModalBottomSheet<RegistroDiario>(
      context: context,
      isScrollControlled: true,
      builder: (context) => RegistroDiaSheet(
        fecha: dia,
        inicial: existente,
        editable: esHoy,
      ),
    );

    if (resultado != null && esHoy) {
      setState(() {
        widget.meta.registros.removeWhere((r) => isSameDay(r.fecha, dia));
        widget.meta.registros.add(resultado);
      });
      widget.onMetaChanged?.call();
    }
  }

  Widget _buildDayCell(
    BuildContext context,
    DateTime day,
    DateTime focusedDay, {
    bool isToday = false,
    bool isSelected = false,
  }) {
    final reg = _registroParaDia(day);
    final theme = Theme.of(context);

    Color? bg;
    Color? fg;

    if (reg != null) {
      bg = colorDiaEstado(reg.estado, theme);
      fg = Colors.white;
    } else if (isSelected) {
      bg = theme.colorScheme.primary.withOpacity(0.3);
    } else if (isToday) {
      bg = theme.colorScheme.primary.withOpacity(0.15);
    }

    final textStyle = TextStyle(
      color: fg ?? theme.textTheme.bodyMedium?.color,
      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
    );

    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text('${day.day}', style: textStyle),
    );
  }

  Future<void> _cambiarBlason() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() {
        widget.meta.blasonPath = picked.path;
        widget.meta.blasonAsset = null;
      });
      widget.onMetaChanged?.call();
    }
  }

  void _abrirAjustes() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsPage(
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
          onSummaryNotificationChanged: widget.onSummaryNotificationChanged,
          widgetsEnabled: widget.widgetsEnabled,
          onWidgetsEnabledChanged: widget.onWidgetsEnabledChanged,
        ),
      ),
    );
  }

  Widget _buildBlasonTrofeo({
    required Widget child,
    required ThemeData theme,
  }) {
    return Center(
      child: Container(
        width: 140,
        height: 140,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              Colors.amber.shade200,
              Colors.amber.shade700,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.9),
                width: 2,
              ),
            ),
            child: ClipOval(child: child),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.meta;
    final dias = meta.diasDesdeInicio;
    final diasLimite = meta.diasHastaFechaLimite;
    final theme = Theme.of(context);

    String textoLimite = 'Sin fecha objetivo definida';
    if (diasLimite != null) {
      final sufijo = diasLimite == 1 || diasLimite == -1 ? 'día' : 'días';
      if (diasLimite > 0) {
        textoLimite = 'Faltan $diasLimite $sufijo para la fecha objetivo.';
      } else if (diasLimite == 0) {
        textoLimite = 'La fecha objetivo es hoy.';
      } else {
        textoLimite = 'La fecha objetivo pasó hace ${-diasLimite} $sufijo.';
      }
    }

    final selectedDay = _selectedDay ?? DateTime.now();
    final registroSeleccionado = _registroParaDia(selectedDay);
    final bool esHoy = isSameDay(selectedDay, DateTime.now());

    Widget blasonWidget;
    final path = meta.blasonPath;
    final asset = meta.blasonAsset;

    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      blasonWidget = _buildBlasonTrofeo(
        child: Image.file(
          File(path),
          fit: BoxFit.cover,
        ),
        theme: theme,
      );
    } else if (asset != null && asset.isNotEmpty) {
      blasonWidget = _buildBlasonTrofeo(
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
        ),
        theme: theme,
      );
    } else {
      blasonWidget = Center(
        child: Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary.withOpacity(0.5),
                theme.colorScheme.primaryContainer.withOpacity(0.8),
              ],
            ),
          ),
          child: const Center(
            child: Text(
              'Sin blason',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(meta.nombre),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Ajustes',
            onPressed: _abrirAjustes,
          ),
          IconButton(
            icon: const Icon(Icons.image),
            tooltip: 'Cambiar blason',
            onPressed: _cambiarBlason,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              blasonWidget,
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    const Text(
                      'Días desde el inicio',
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$dias',
                      style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Iniciaste el ${formatearFecha(meta.fechaInicio)}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tipo: ${meta.tipo}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(textoLimite),
              if (meta.descripcion != null && meta.descripcion!.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Descripción',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(meta.descripcion!),
              ],
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),

              // Calendario plegable
              ExpansionTile(
                initiallyExpanded: false,
                title: const Text(
                  'Calendario y registro diario',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                children: [
                  const SizedBox(height: 8),
                  TableCalendar<RegistroDiario>(
                    firstDay: DateTime(1950),
                    lastDay: DateTime(2100),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    selectedDayPredicate: (day) =>
                        _selectedDay != null && isSameDay(day, _selectedDay),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    onFormatChanged: (format) {
                      setState(() {
                        _calendarFormat = format;
                      });
                    },
                    eventLoader: (day) {
                      final reg = _registroParaDia(day);
                      return reg != null ? [reg] : [];
                    },
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, focusedDay) =>
                          _buildDayCell(context, day, focusedDay),
                      todayBuilder: (context, day, focusedDay) =>
                          _buildDayCell(context, day, focusedDay,
                              isToday: true),
                      selectedBuilder: (context, day, focusedDay) =>
                          _buildDayCell(context, day, focusedDay,
                              isSelected: true),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Día seleccionado: ${formatearFecha(selectedDay)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Estado: ${labelDiaEstado(registroSeleccionado?.estado ?? DiaEstado.neutro)}',
                          ),
                          if (registroSeleccionado?.nota != null &&
                              registroSeleccionado!.nota!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'Nota:',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(registroSeleccionado.nota!),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () =>
                                    _abrirRegistroDia(selectedDay),
                                icon: const Icon(Icons.edit_calendar),
                                label: Text(
                                  esHoy
                                      ? 'Registrar hoy'
                                      : 'Ver registro (solo lectura)',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (!esHoy)
                    const Padding(
                      padding:
                          EdgeInsets.only(bottom: 8, left: 8, right: 8),
                      child: Text(
                        'Solo puedes editar el día actual. '
                        'Los días pasados y futuros son solo de lectura.',
                        style: TextStyle(
                            fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              // Historial plegable
              ExpansionTile(
                initiallyExpanded: false,
                title: const Text(
                  'Historial',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                children: [
                  const SizedBox(height: 8),
                  if (widget.meta.registros.isEmpty)
                    const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                          'Todavía no tienes registros para esta meta.'),
                    )
                  else
                    ..._registrosOrdenadosDesc().map(
                      (r) => ListTile(
                        leading: Icon(
                          iconDiaEstado(r.estado),
                          color: colorDiaEstado(
                              r.estado, Theme.of(context)),
                        ),
                        title: Text(
                          '${formatearFecha(r.fecha)} — ${labelDiaEstado(r.estado)}',
                        ),
                        subtitle: (r.nota?.isNotEmpty ?? false)
                            ? Text(r.nota!)
                            : null,
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            _abrirRegistroDia(DateTime.now()), // acceso directo al día de hoy
        icon: const Icon(Icons.add),
        label: const Text('Registrar hoy'),
      ),
    );
  }
}

/// ------------------------- Sheet de registro diario -------------------------

class RegistroDiaSheet extends StatefulWidget {
  final DateTime fecha;
  final RegistroDiario? inicial;
  final bool editable;

  const RegistroDiaSheet({
    super.key,
    required this.fecha,
    this.inicial,
    required this.editable,
  });

  @override
  State<RegistroDiaSheet> createState() => _RegistroDiaSheetState();
}

class _RegistroDiaSheetState extends State<RegistroDiaSheet> {
  late DiaEstado _estado;
  late TextEditingController _notaCtrl;

  @override
  void initState() {
    super.initState();
    _estado = widget.inicial?.estado ?? DiaEstado.productivo;
    _notaCtrl = TextEditingController(text: widget.inicial?.nota ?? '');
  }

  @override
  void dispose() {
    _notaCtrl.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!widget.editable) {
      Navigator.of(context).pop(); // seguridad
      return;
    }
    final nota = _notaCtrl.text.trim();
    final reg = RegistroDiario(
      fecha: widget.fecha,
      estado: _estado,
      nota: nota.isEmpty ? null : nota,
    );
    Navigator.of(context).pop(reg);
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;
    final safePadding = MediaQuery.of(context).padding;
    final bool editable = widget.editable;

    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: viewInsets.bottom + safePadding.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Registro del ${formatearFecha(widget.fecha)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (!editable)
                const Text(
                  'Este día ya pasó o está en el futuro.\n'
                  'Solo puedes editar el día actual; '
                  'este registro es de solo lectura.',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DiaEstado>(
                value: _estado,
                decoration: const InputDecoration(
                  labelText: 'Tipo de día',
                  border: OutlineInputBorder(),
                ),
                items: DiaEstado.values
                    .map(
                      (e) => DropdownMenuItem<DiaEstado>(
                        value: e,
                        child: Text(labelDiaEstado(e)),
                      ),
                    )
                    .toList(),
                onChanged: editable
                    ? (value) {
                        if (value != null) {
                          setState(() {
                            _estado = value;
                          });
                        }
                      }
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notaCtrl,
                maxLines: 4,
                readOnly: !editable,
                decoration: const InputDecoration(
                  labelText: 'Nota',
                  hintText: '¿Qué pasó hoy? ¿Cómo te sentiste?',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                  const SizedBox(width: 12),
                  if (editable)
                    ElevatedButton(
                      onPressed: _guardar,
                      child: const Text('Guardar'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
