import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// «Hoy · 14:05», «Ayer · 09:30» o «3 dic · 18:00».
String etiquetaFecha(DateTime fecha, {DateTime? ahora}) {
  final hoy = DateUtils.dateOnly(ahora ?? DateTime.now());
  final dia = DateUtils.dateOnly(fecha);
  final etiqueta = dia == hoy
      ? 'Hoy'
      : dia == hoy.subtract(const Duration(days: 1))
          ? 'Ayer'
          : DateFormat('d MMM', 'es_CO').format(fecha);
  return '$etiqueta · ${DateFormat.Hm().format(fecha)}';
}

/// Fecha y luego hora; null si se cancela cualquiera de los dos pasos.
Future<DateTime?> elegirFechaHora(BuildContext context, DateTime inicial) async {
  final d = await showDatePicker(
    context: context,
    initialDate: inicial,
    firstDate: DateTime(2020),
    lastDate: DateTime.now().add(const Duration(days: 1)),
  );
  if (d == null || !context.mounted) return null;
  final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(inicial));
  if (t == null) return null;
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}
