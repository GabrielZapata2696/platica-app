/// Estado de una categoría frente a su tope mensual (RF-08).
/// ponytail: periodo mensual, así que el tope no se prorratea por días.
class EstadoTope {
  const EstadoTope(this.gastado, this.tope);

  final int gastado;
  final int tope;

  bool get excedido => gastado > tope;

  /// Desde 80% del tope y sin pasarse.
  bool get cerca => !excedido && gastado * 100 >= tope * 80;
  int get exceso => excedido ? gastado - tope : 0;
  int get restante => excedido ? 0 : tope - gastado;

  /// Avance de la barra, de 0 a 1 (se queda llena si te pasas).
  double get progreso => tope <= 0 ? 1 : (gastado / tope).clamp(0.0, 1.0);
}
