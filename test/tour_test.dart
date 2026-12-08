import 'package:flutter_test/flutter_test.dart';
import 'package:platica/dominio/tour.dart';

void main() {
  test('el tour sale la primera vez y mientras no se haya terminado', () {
    expect(debeMostrarTour(null), isTrue);
    expect(debeMostrarTour('0'), isTrue);
    expect(debeMostrarTour(''), isTrue);
  });

  test('el tour no vuelve a salir una vez visto', () {
    expect(debeMostrarTour('1'), isFalse);
  });
}
