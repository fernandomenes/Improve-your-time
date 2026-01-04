import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:desktop_drop/desktop_drop.dart';

import 'models.dart';
import 'repositories.dart';
import 'detalle_meta_page.dart';
import 'settings_page.dart';

/// ------------------------- Lista de metas -------------------------

class ListaMetasPage extends StatefulWidget {
  final MetaRepository repository;
  final List<MetaProyecto> initialMetas;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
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
  final bool widgetsEnabled;
  final ValueChanged<bool> onSummaryNotificationChanged;
  final ValueChanged<bool> onWidgetsEnabledChanged;

  // Para que el App raíz pueda refrescar la notificación resumen
  final ValueChanged<List<MetaProyecto>> onMetasChanged;

  const ListaMetasPage({
    super.key,
    required this.repository,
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
  State<ListaMetasPage> createState() => _ListaMetasPageState();
}

class _ListaMetasPageState extends State<ListaMetasPage> {
  late List<MetaProyecto> _metas;

  @override
  void initState() {
    super.initState();
    _metas = List.of(widget.initialMetas);
  }

  Future<void> _guardarMetas() async {
    await widget.repository.saveMetas(_metas);
    widget.onMetasChanged(List<MetaProyecto>.from(_metas));
  }

  Future<void> _abrirNuevaMetaSheet() async {
    final nuevaMeta = await showModalBottomSheet<MetaProyecto>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const NuevaMetaSheet(),
    );
    if (nuevaMeta != null) {
      setState(() {
        _metas.add(nuevaMeta);
      });
      await _guardarMetas();
    }
  }

  Future<void> _abrirDetalle(MetaProyecto meta) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetalleMetaPage(
          meta: meta,
          onMetaChanged: () {
            setState(() {});
            _guardarMetas();
          },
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
        ),
      ),
    );
  }

  Future<void> _confirmEliminarMeta(int index) async {
    final meta = _metas[index];
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar meta'),
        content: Text(
          '¿Seguro que quieres eliminar "${meta.nombre}"?\n'
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      setState(() {
        _metas.removeAt(index);
      });
      await _guardarMetas();
    }
  }

  Widget _buildLeading(MetaProyecto meta, int dias, BuildContext context) {
    final path = meta.blasonPath;
    final asset = meta.blasonAsset;

    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      // Imagen desde archivo + badge
      return SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(path),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              right: -4,
              bottom: -4,
              child: _buildDiasBadge(dias),
            ),
          ],
        ),
      );
    } else if (asset != null && asset.isNotEmpty) {
      // Icono predefinido (asset) + badge
      return SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                asset,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              right: -4,
              bottom: -4,
              child: _buildDiasBadge(dias),
            ),
          ],
        ),
      );
    } else {
      // Sin blason: avatar circular
      return CircleAvatar(
        radius: 24,
        child: Text(
          '$dias',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
  }

  Widget _buildDiasBadge(int dias) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Text(
        '$dias',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final privacy = widget.privacyMode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis metas y contadores'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Ajustes',
            onPressed: _abrirAjustes,
          ),
        ],
      ),
      body: SafeArea( // 👈 evita chocar con barra de sistema (arriba/abajo)
        child: _metas.isEmpty
            ? const Center(
                child: Text(
                  'Aún no tienes metas.\nPulsa el botón + para crear la primera.',
                  textAlign: TextAlign.center,
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _metas.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final meta = _metas[index];
                  final dias = meta.diasDesdeInicio;
                  final diasLimite = meta.diasHastaFechaLimite;

                  String extra = 'Desde: ${formatearFecha(meta.fechaInicio)}';
                  if (diasLimite != null) {
                    final sufijo =
                        diasLimite == 1 || diasLimite == -1 ? 'día' : 'días';
                    if (diasLimite > 0) {
                      extra += '\nFecha objetivo en $diasLimite $sufijo';
                    } else if (diasLimite == 0) {
                      extra += '\nFecha objetivo: hoy';
                    } else {
                      extra +=
                          '\nFecha objetivo pasó hace ${-diasLimite} $sufijo';
                    }
                  }

                  String titleText = privacy ? 'Meta privada' : meta.nombre;

                  String subtitleText;
                  if (privacy) {
                    subtitleText =
                        'Días desde el inicio: $dias\nDesde: ${formatearFecha(meta.fechaInicio)}';
                    if (diasLimite != null) {
                      final sufijo =
                          diasLimite == 1 || diasLimite == -1 ? 'día' : 'días';
                      if (diasLimite > 0) {
                        subtitleText +=
                            '\nFecha objetivo en $diasLimite $sufijo';
                      } else if (diasLimite == 0) {
                        subtitleText += '\nFecha objetivo: hoy';
                      } else {
                        subtitleText +=
                            '\nFecha objetivo pasó hace ${-diasLimite} $sufijo';
                      }
                    }
                  } else {
                    String lineaTipo = meta.tipo;
                    if (meta.descripcion != null &&
                        meta.descripcion!.isNotEmpty) {
                      lineaTipo = '$lineaTipo — ${meta.descripcion}';
                    }
                    subtitleText = '$lineaTipo\n$extra';
                  }

                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      leading: _buildLeading(meta, dias, context),
                      title: Text(
                        titleText,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(subtitleText),
                      isThreeLine: true,
                      onTap: () => _abrirDetalle(meta),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Eliminar meta',
                        onPressed: () => _confirmEliminarMeta(index),
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirNuevaMetaSheet,
        icon: const Icon(Icons.add),
        label: const Text('Nueva meta'),
      ),
    );
  }
}
/// ------------------------- Crear nueva meta -------------------------

class NuevaMetaSheet extends StatefulWidget {
  const NuevaMetaSheet({super.key});

  @override
  State<NuevaMetaSheet> createState() => _NuevaMetaSheetState();
}

class _NuevaMetaSheetState extends State<NuevaMetaSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  final List<String> _tipos = const [
    'Dejar hábito',
    'Crear hábito',
    'Emprendimiento',
  ];

  String _tipoSeleccionado = 'Crear hábito';
  String? _blasonAsset; // icono predefinido
  DateTime _fechaInicio = DateTime.now();
  DateTime? _fechaLimite; // solo para Emprendimiento
  String? _blasonPath;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _descripcionCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFechaInicio() async {
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: _fechaInicio,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (seleccionada != null) {
      setState(() {
        _fechaInicio = seleccionada;
      });
    }
  }

  Future<void> _seleccionarFechaLimite() async {
    final base = _fechaLimite ?? _fechaInicio.add(const Duration(days: 30));
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: _fechaInicio,
      lastDate: DateTime(2100),
    );
    if (seleccionada != null) {
      setState(() {
        _fechaLimite = seleccionada;
      });
    }
  }

  Future<void> _seleccionarBlason() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() {
        _blasonPath = picked.path;
        _blasonAsset = null; // para que deje de estar seleccionado el preset
      });
    }
  }

  void _guardar() {
    if (_formKey.currentState?.validate() != true) return;

    final desc = _descripcionCtrl.text.trim();

    final meta = MetaProyecto(
      id: DateTime.now().millisecondsSinceEpoch, // ID único
      nombre: _nombreCtrl.text.trim(),
      tipo: _tipoSeleccionado,
      fechaInicio: _fechaInicio,
      fechaLimite:
          _tipoSeleccionado == 'Emprendimiento' ? _fechaLimite : null,
      descripcion: desc.isEmpty ? null : desc,
      blasonPath: _blasonPath,
      blasonAsset: _blasonAsset,
      registros: [],
    );

    Navigator.of(context).pop(meta);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final viewInsets = mediaQuery.viewInsets; // teclado
    final theme = Theme.of(context);

    Widget previewCore;
    if (_blasonPath != null &&
        _blasonPath!.isNotEmpty &&
        File(_blasonPath!).existsSync()) {
      previewCore = AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(_blasonPath!),
            fit: BoxFit.cover,
          ),
        ),
      );
    } else if (_blasonAsset != null && _blasonAsset!.isNotEmpty) {
      previewCore = AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            _blasonAsset!,
            fit: BoxFit.cover,
          ),
        ),
      );
    } else {
      previewCore = AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor),
          ),
          child: const Center(
            child: Text(
              'Sin blason seleccionado\n'
              '(en escritorio puedes arrastrar una imagen aquí)',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
      );
    }

    Widget previewBlason;
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      previewBlason = DropTarget(
        onDragDone: (details) {
          if (details.files.isNotEmpty) {
            final file = details.files.first;
            final path = file.path;
            if (path != null && path.isNotEmpty) {
              setState(() {
                _blasonPath = path;
                _blasonAsset = null; // preferimos la imagen arrastrada
              });
            }
          }
        },
        child: previewCore,
      );
    } else {
      previewBlason = previewCore;
    }

    return SafeArea(
      // bottom = true por defecto → respeta barra del sistema
      top: false,
      left: false,
      right: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          // Si hay teclado: teclado + margen pequeño.
          // Si no hay teclado: solo margen pequeño.
          bottom: viewInsets.bottom > 0 ? viewInsets.bottom + 12 : 12,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nueva meta / proyecto',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nombreCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    hintText:
                        'Ej. Dejar alcohol, Gimnasio, Lectura, Emprendimiento...',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Escribe un nombre para la meta';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descripcionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    hintText:
                        '¿Qué significa esta meta? ¿Qué esperas lograr exactamente?',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _tipoSeleccionado,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de meta',
                    border: OutlineInputBorder(),
                  ),
                  items: _tipos
                      .map(
                        (t) => DropdownMenuItem<String>(
                          value: t,
                          child: Text(t),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _tipoSeleccionado = value;
                      if (_tipoSeleccionado != 'Emprendimiento') {
                        _fechaLimite = null;
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Fecha de inicio'),
                  subtitle: Text(formatearFecha(_fechaInicio)),
                  trailing: TextButton(
                    onPressed: _seleccionarFechaInicio,
                    child: const Text('Cambiar'),
                  ),
                ),
                if (_tipoSeleccionado == 'Emprendimiento') ...[
                  const SizedBox(height: 4),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fecha objetivo'),
                    subtitle: Text(
                      _fechaLimite == null
                          ? 'Sin definir'
                          : formatearFecha(_fechaLimite!),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_fechaLimite != null)
                          IconButton(
                            tooltip: 'Quitar fecha objetivo',
                            onPressed: () {
                              setState(() {
                                _fechaLimite = null;
                              });
                            },
                            icon: const Icon(Icons.clear),
                          ),
                        TextButton(
                          onPressed: _seleccionarFechaLimite,
                          child: const Text('Elegir'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Blason / carátula',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                previewBlason,
                const SizedBox(height: 8),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _seleccionarBlason,
                      icon: const Icon(Icons.image),
                      label: const Text('Elegir desde galería'),
                    ),
                    const SizedBox(width: 8),
                    if (_blasonPath != null || _blasonAsset != null)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _blasonPath = null;
                            _blasonAsset = null;
                          });
                        },
                        child: const Text('Quitar blason'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _BlasonPresetChip(
                      label: 'Fuerza',
                      assetPath: 'assets/blasones/fuerza.png',
                      selected: _blasonAsset == 'assets/blasones/fuerza.png',
                      onTap: () {
                        setState(() {
                          _blasonAsset = 'assets/blasones/fuerza.png';
                          _blasonPath = null;
                        });
                      },
                    ),
                    _BlasonPresetChip(
                      label: 'Claridad',
                      assetPath: 'assets/blasones/claridad.png',
                      selected: _blasonAsset == 'assets/blasones/claridad.png',
                      onTap: () {
                        setState(() {
                          _blasonAsset = 'assets/blasones/claridad.png';
                          _blasonPath = null;
                        });
                      },
                    ),
                    _BlasonPresetChip(
                      label: 'Renovación',
                      assetPath: 'assets/blasones/renovacion.png',
                      selected:
                          _blasonAsset == 'assets/blasones/renovacion.png',
                      onTap: () {
                        setState(() {
                          _blasonAsset = 'assets/blasones/renovacion.png';
                          _blasonPath = null;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                    const SizedBox(width: 12),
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
      ),
    );
  }
}

class _BlasonPresetChip extends StatelessWidget {
  final String label;
  final String assetPath;
  final bool selected;
  final VoidCallback onTap;

  const _BlasonPresetChip({
    required this.label,
    required this.assetPath,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? theme.colorScheme.primary : theme.dividerColor,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                assetPath,
                height: 40,
                width: 40,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
