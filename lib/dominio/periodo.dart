/// Periodo mensual: del día 1 a las 00:00 al día 1 del mes siguiente (fin exclusivo).
/// ponytail: solo mensual (así cobra Gabriel); semanal/quincenal se agregan aquí si hacen falta.
class Periodo {
  const Periodo(this.inicio);

  factory Periodo.de(DateTime f) => Periodo(DateTime(f.year, f.month));

  final DateTime inicio;

  DateTime get fin => DateTime(inicio.year, inicio.month + 1);
  Periodo get anterior => Periodo(DateTime(inicio.year, inicio.month - 1));
  Periodo get siguiente => Periodo(DateTime(inicio.year, inicio.month + 1));
  bool contiene(DateTime f) => !f.isBefore(inicio) && f.isBefore(fin);

  @override
  bool operator ==(Object other) => other is Periodo && other.inicio == inicio;

  @override
  int get hashCode => inicio.hashCode;
}
