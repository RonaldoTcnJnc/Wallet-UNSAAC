import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Reto 1: Reglas de Firestore (Automatizadas)', () {
    test('Ejecutar suite de pruebas de reglas en Node.js', () async {
      // Esta prueba invoca el script de npm que ejecuta el emulador y las reglas
      // Requiere tener instalado firebase-tools y node_modules
      final result = await Process.run('npm', [
        'run',
        'test:rules',
      ], runInShell: true);

      if (result.exitCode != 0) {
        debugPrint('Error ejecutando pruebas de reglas:');
        debugPrint(result.stdout);
        debugPrint(result.stderr);
      }

      expect(
        result.exitCode,
        0,
        reason: 'La suite de reglas de Firestore falló',
      );
    });
  });
}
