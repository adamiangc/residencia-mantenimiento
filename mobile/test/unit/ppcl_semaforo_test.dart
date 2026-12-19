import 'package:flutter_test/flutter_test.dart';

import 'package:residencia_mobile/data/ppcl/ppcl_semaforo.dart';

void main() {
  group('puntos-terminales', () {
    test('TFria < 20 OK', () {
      expect(evaluarSemaforo('puntos-terminales', 'TFria', 15),
          SemaforoEstado.ok);
    });
    test('TFria >= 20 fuera', () {
      expect(evaluarSemaforo('puntos-terminales', 'TFria', 20),
          SemaforoEstado.fueraDeRango);
    });
    test('TCal >= 60 OK', () {
      expect(evaluarSemaforo('puntos-terminales', 'TCal', 62),
          SemaforoEstado.ok);
    });
    test('TCal < 60 fuera', () {
      expect(evaluarSemaforo('puntos-terminales', 'TCal', 55),
          SemaforoEstado.fueraDeRango);
    });
    test('Cloro en rango OK', () {
      expect(evaluarSemaforo('puntos-terminales', 'Cloro', 0.7),
          SemaforoEstado.ok);
    });
    test('Cloro fuera de rango', () {
      expect(evaluarSemaforo('puntos-terminales', 'Cloro', 0.2),
          SemaforoEstado.fueraDeRango);
    });
  });

  group('turbidez', () {
    test('TurbidezFria < 4 OK', () {
      expect(evaluarSemaforo('turbidez', 'TurbidezFria', 2),
          SemaforoEstado.ok);
    });
    test('TurbidezCal >= 4 fuera', () {
      expect(evaluarSemaforo('turbidez', 'TurbidezCal', 5),
          SemaforoEstado.fueraDeRango);
    });
  });

  group('cloro-ph', () {
    test('Ph en rango OK', () {
      expect(evaluarSemaforo('cloro-ph', 'Ph', 7.2), SemaforoEstado.ok);
    });
    test('Ph fuera', () {
      expect(evaluarSemaforo('cloro-ph', 'Ph', 9.0),
          SemaforoEstado.fueraDeRango);
    });
  });

  group('depositos-afch', () {
    test('Temperatura >= 60 OK', () {
      expect(evaluarSemaforo('depositos-afch', 'Temperatura', 65),
          SemaforoEstado.ok);
    });
    test('Temperatura < 60 fuera', () {
      expect(evaluarSemaforo('depositos-afch', 'Temperatura', 50),
          SemaforoEstado.fueraDeRango);
    });
  });

  group('incendios', () {
    test('Cloro 0.5-1.0 OK', () {
      expect(evaluarSemaforo('incendios', 'Cloro', 0.6), SemaforoEstado.ok);
    });
    test('Ph 6.5-9.0 OK', () {
      expect(evaluarSemaforo('incendios', 'Ph', 8.5), SemaforoEstado.ok);
    });
  });

  group('sin regla', () {
    test('slug desconocido → null', () {
      expect(evaluarSemaforo('desconocida', 'Cloro', 0.5), isNull);
    });
    test('campo sin regla → null', () {
      expect(evaluarSemaforo('cloro-ph', 'Observaciones', 1), isNull);
    });
  });
}