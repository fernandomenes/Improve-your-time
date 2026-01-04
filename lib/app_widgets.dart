// lib/app_widgets.dart

import 'package:home_widget/home_widget.dart';

import 'models.dart';

class AppWidgets {
  // Nombre lógico del widget. Debe coincidir con lo que configures en Android/iOS.
  static const String androidWidgetName = 'HabitWidgetProvider';
  static const String iosWidgetName = 'HabitWidget';

  /// Actualiza el widget principal con la meta/hábito destacado.
  static Future<void> updateMainHabitWidget(MetaProyecto? meta) async {
    if (meta == null) {
      await HomeWidget.saveWidgetData<String>('habit_title', 'Sin meta');
      await HomeWidget.saveWidgetData<String>('habit_days', '0 días');
      await HomeWidget.saveWidgetData<String>('habit_image', '');
    } else {
      final dias = meta.diasDesdeInicio;
      final sufijo = dias == 1 ? 'día' : 'días';
      final diasTexto = '$dias $sufijo';

      await HomeWidget.saveWidgetData<String>(
          'habit_title', meta.nombre);
      await HomeWidget.saveWidgetData<String>(
          'habit_days', diasTexto);
      await HomeWidget.saveWidgetData<String>(
          'habit_image', meta.blasonPath ?? '');
    }

    // Dispara el redraw del widget
    await HomeWidget.updateWidget(
      name: iosWidgetName,
      androidName: androidWidgetName,
    );
  }
}
