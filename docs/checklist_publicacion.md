# Checklist de publicación y entregable E4 — Wallet UNSAAC (Sesión 10)

## A. Lista de verificación de publicación (Paso 16)

| N.º | Verificación | Estado | Evidencia / nota |
|---:|---|---|---|
| 1 | `versionCode` incrementado (`10.0.0+10`) | [x] | `pubspec.yaml` |
| 2 | Keystore generado y respaldado fuera de Git | [ ] | Pendiente de generación local segura (`android/keystore/wallet-unsaac.jks`) |
| 3 | `key.properties` fuera de Git y `.gitignore` verificado | [x] | `android/key.properties.example` creado; `.gitignore` cubre `android/key.properties`, `android/keystore/`, `*.jks`, `*.keystore` |
| 4 | Firma release condicional configurada en Gradle | [x] | `android/app/build.gradle.kts` |
| 5 | AAB compilado (`--release --obfuscate --split-debug-info=build/symbols`) | [x] | Verificación compilada en `build/app/outputs/bundle/release/app-release.aab` (54.5 MB / 52 MiB) con firma `debug` local; recompilar tras crear `android/key.properties` para firma `release` oficial |
| 6 | AAB verificado con `bundletool` y APK universal probado | [ ] | Requiere `bundletool` y AAB release firmado |
| 7 | App creada en Google Play Console | [ ] | Requiere cuenta de desarrollador de prueba / docente |
| 8 | Ficha de tienda completa (ícono 512×512, gráfico 1024×500, capturas, contacto) | [ ] | Play Console |
| 9 | Seguridad de datos y clasificación de contenido completas | [ ] | Tabla preparada en `docs/publicacion.md` |
| 10 | AAB subido a la pista de prueba interna | [ ] | Play Console → Pruebas → Prueba interna |
| 11 | Instalación desde Google Play verificada | [ ] | Captura en `Sesion10/Evidencias/` |
| 12 | Manuales, guion de video y estructura de póster listos | [x] | `docs/manual_usuario.md`, `docs/manual_tecnico.md`, `docs/guion_video.md`, `docs/poster.md` |
| 13 | Sustentación individual preparada | [x] | Preguntas clave en `docs/manual_tecnico.md` |

## B. Lista de verificación del entregable E4

| N.º | Verificación | Estado | Ubicación / nota |
|---:|---|---|---|
| 1 | Producto completo funcionando en dispositivo | [ ] | Verificar sobre APK/AAB release en emulador o teléfono |
| 2 | AAB firmado o APK release | [~] | AAB de verificación compilado (`app-release.aab`, 54.5 MB, firma `debug` local). Para publicación oficial falta firmar con keystore `release` definitivo |
| 3 | Repositorio con README y commits | [x] | Rama `sesion-10` |
| 4 | Manual de usuario | [x] | `docs/manual_usuario.md` |
| 5 | Manual técnico | [x] | `docs/manual_tecnico.md` |
| 6 | Video de demostración (3 a 5 min, no listado) | [ ] | Guion listo en `docs/guion_video.md` (falta grabar y enlazar) |
| 7 | Póster | [ ] | Estructura lista en `docs/poster.md` (falta exportar arte final con QR) |
| 8 | Checklist de publicación | [x] | `docs/checklist_publicacion.md` |
| 9 | Sustentación individual | [ ] | Preparar defensa oral de cualquier archivo del repositorio |

## C. Calidad de base verificada

- [x] Rama `sesion-10` creada desde `sesion-09`.
- [x] `flutter pub get` ejecutado correctamente (Flutter 3.47.8 / Dart 3.13.7).
- [x] Suite de pruebas: **182 pruebas aprobadas** (`+182: All tests passed!`).
- [x] `flutter analyze`: **0 observaciones** (se corrigieron los 2 *warnings* heredados en `lib/evidence_s8_main.dart` y `lib/features/weather/presentation/blocs/weather/weather_bloc.dart`).
- [x] Sin secretos ni archivos de firma rastreados por Git.

## D. Resumen para informe: ¿qué falta para publicar oficialmente?

1. Generar el keystore definitivo (`android/keystore/wallet-unsaac.jks`) y crear `android/key.properties` local (con respaldo fuera del repo).
2. Recompilar el AAB release para que quede firmado con la clave `release` definitiva (no `debug`) y resguardar `build/symbols/` en privado.
3. Verificar el AAB firmado con `bundletool` y probar el APK universal en un dispositivo real.
4. Contar con una cuenta de desarrollador en Google Play Console y publicar una URL de política de privacidad.
5. Completar la ficha de tienda (ícono `512 × 512`, gráfico destacado `1024 × 500`, capturas reales sin datos personales, correo de contacto), Seguridad de datos y Clasificación de contenido.
6. Subir el AAB a la pista de prueba interna/cerrada, invitar testers, instalar desde Play y enviar a revisión si se pasa a producción.
7. Grabar el video E4 (no listado) y exportar el póster final con QR.
