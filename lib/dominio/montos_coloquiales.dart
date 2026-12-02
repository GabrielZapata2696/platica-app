/// Convierte la jerga de montos colombiana a cifras antes de mandar el texto a la IA,
/// para que el resultado no dependa del modelo:
/// «15 lucas» → 15000 · «20 mil» → 20000 · «2,5 mil» → 2500 · «una luka» → 1000
/// «3 palos» → 3000000 · «un millón» → 1000000.
/// Los números en letras («quince lucas») los resuelve el prompt de la IA.
/// ponytail: «1.500 mil» se leería como 1,5 mil; no aparece al dictar.
String normalizarMontos(String texto) {
  const fin = r'(?![\p{L}])';
  var t = texto;

  RegExp r(String p) => RegExp(p, caseSensitive: false, unicode: true);

  t = t.replaceAll(r('\\b(?:un|una)\\s+(?:palo|mill[oó]n)$fin'), '1000000');
  t = t.replaceAllMapped(r('(\\d+)\\s*(?:palos?|mill[oó]n(?:es)?)$fin'),
      (m) => '${int.parse(m[1]!) * 1000000}');
  t = t.replaceAll(r('\\b(?:un|una)\\s+(?:luca|luka)$fin'), '1000');
  t = t.replaceAllMapped(r('(\\d+)(?:[.,](\\d{1,3}))?\\s*(?:lucas?|lukas?|mil)$fin'), (m) {
    final frac = (m[2] ?? '').padRight(3, '0');
    return '${int.parse(m[1]!) * 1000 + int.parse(frac)}';
  });
  return t;
}
