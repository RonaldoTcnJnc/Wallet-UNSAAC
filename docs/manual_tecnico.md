# Manual técnico — Wallet UNSAAC

**Versión:** `10.0.0+10`  
**Curso:** Desarrollo de Software II (IF616BIN) — UNSAAC  
**Entorno verificado:** Flutter `3.47.8` (channel stable) · Dart `3.13.7` · Java 17

---

## 1. Arquitectura

El proyecto sigue una arquitectura por capas organizada por funcionalidad (*feature-first*) con regla de dependencia unidireccional:

```text
presentation  →  domain  ←  data
```

- **Dominio (Dart puro):** entidades, contratos de repositorio y calculadoras (`DashboardCalculator`, `DashboardCsvExporter`). No importa `flutter/material.dart`, `cloud_firestore`, `http` ni `fl_chart`.
- **Datos:** implementaciones concretas (`FirestoreWalletRepository`, `InMemoryWalletRepository`, `FirebaseAuthRepository`, `InMemoryAuthRepository`, `OpenMeteoWeatherRepository`, `ExchangeRateRepository`), mappers y caché (`SharedPreferencesWeatherCache`).
- **Presentación:** páginas, widgets y gestión de estado (`flutter_bloc` + `Cubit`).

### Estructura principal (`lib/`)

```text
lib/
├── app.dart                  # Inyección de repositorios, BLoCs, Cubits y MaterialApp.router
├── main.dart                 # Arranque: binding, tema, FirebaseBootstrap y caché de clima
├── firebase_options.dart     # Configuración pública de cliente FlutterFire
├── core/
│   ├── config/               # ApiConfig (--dart-define), FirebaseBootstrap, FirebaseStatus
│   ├── navigation/           # AppRoutes, AppRouter (GoRouter), GoRouterRefreshStream
│   ├── privacy/              # PrivacyCubit y PrivacyState
│   ├── theme/                # AppTheme (Material 3), ThemeCubit, ThemePreferences
│   └── utils/                # Formateo monetario (money.dart)
└── features/
    ├── auth/                 # Autenticación, perfil, validadores y AuthBloc
    ├── wallet/               # Movimientos CRUD, borrado lógico, papelera, MovementsBloc
    ├── dashboard/            # DashboardCalculator, exportación CSV, gráficas fl_chart
    ├── weather/              # API Open-Meteo, caché local, WeatherBloc
    └── exchange/             # API tipo de cambio, ExchangeBloc
```

## 2. Gestión de estado y navegación

- **Gestión de estado:**
  - `AuthBloc`: sesión, registro, inicio/cierre de sesión y expiración.
  - `MovementsBloc`: suscripción reactiva a movimientos, creación, edición optimista, borrado lógico y restauración.
  - `WeatherBloc` y `ExchangeBloc`: consumo de APIs REST con estados inicial, carga, listo (incluido caché) y fallo.
  - `ThemeCubit` y `PrivacyCubit`: preferencias de interfaz simples.
- **Navegación (`GoRouter`):**
  - Rutas públicas: `/splash`, `/login`, `/register`.
  - Shell con `StatefulShellRoute.indexedStack`: `/home` (con subruta `/home/trash`), `/dashboard`, `/profile` y `/settings` (con `/settings/:section`).
  - Detalle protegido: `/movement/:id` (soporta deep link `wallet://movement/:id`).
  - Redirect reactivo mediante `GoRouterRefreshStream(authBloc.stream)` y `RouteErrorPage` para rutas desconocidas.

## 3. Persistencia, APIs y seguridad

### Cloud Firestore
- Colección por usuario: `users/{uid}/transactions/{txId}`.
- Reglas (`firestore.rules`):
  - Aislamiento estricto por dueño (`request.auth != null && request.auth.uid == uid`).
  - Validación de campos permitidos, tipos, longitudes, `amount > 0 && amount <= 1000000` y `type in ['income', 'expense']`.
  - Auditoría de creación (`createdAt`, `updatedAt` iguales a `request.time`, `createdBy == request.auth.uid`) e inmutabilidad de `createdAt` y `createdBy` en actualizaciones.
- Pruebas automatizadas de reglas: `firestore.rules.test.mjs` (`@firebase/rules-unit-testing`) contra emulador local en puerto `8080` (`npm run test:rules`).

### Configuración externa (`--dart-define`)
`lib/core/config/api_config.dart` lee en compilación:
- `OPEN_METEO_BASE_URL` (por defecto `https://api.open-meteo.com`)
- `OPEN_METEO_API_KEY` (opcional, vacío por defecto)

Las APIs REST están desacopladas del modelo financiero.

### Secretos y `.gitignore`
Quedan excluidos del control de versiones:
- `google-services.json`, `ios/Runner/GoogleService-Info.plist`, `serviceAccountKey.json`
- `android/key.properties`, `key.properties`, `android/keystore/`, `*.jks`, `*.keystore`
- `/build/` (incluidos artefactos y `build/symbols/`), `/coverage/`, `/node_modules/`

## 4. Pruebas y rendimiento

```bash
flutter pub get
flutter analyze
flutter test
flutter test --coverage
```

- **Suite de pruebas verificada:** `182` pruebas aprobadas (`+182: All tests passed!`).
- **Prueba de integración:** `integration_test/app_test.dart` (flujo crítico: acceso → billetera → panel). Requiere dispositivo o emulador.
- **Benchmark (`test/dashboard_benchmark_test.dart`):**
  - 1,000 movimientos: ~6.40 ms promedio (dentro del presupuesto de 16 ms).
  - 10,000 movimientos: ~24.90 ms promedio (supera un frame; justifica `compute` en `DashboardCalculator.buildAsync`).
- **Documentación complementaria:**
  - [Cobertura](cobertura.md)
  - [Informe de rendimiento](informe_rendimiento.md)
  - [Informe de seguridad](seguridad.md)

## 5. Firma y compilación de release (Android)

Ver el paso a paso completo en [publicacion.md](publicacion.md).

Resumen de comandos:

```bash
# 1. Generar keystore (una sola vez, fuera de Git)
mkdir -p android/keystore
keytool -genkey -v \
  -keystore android/keystore/wallet-unsaac.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias wallet-unsaac

# 2. Copiar plantilla de firma
cp android/key.properties.example android/key.properties

# 3. Compilar AAB release ofuscado
flutter clean
flutter pub get
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/symbols

# 4. Verificar AAB con bundletool
bundletool build-apks \
  --bundle=build/app/outputs/bundle/release/app-release.aab \
  --output=build/wallet.apks \
  --mode=universal
bundletool install-apks --apks=build/wallet.apks
```

## 6. Guía rápida para sustentación individual

Preguntas clave que cada integrante debe poder responder:

1. **¿Por qué esta arquitectura?** Separa presentación, dominio puro y datos; permite probar lógica y BLoCs sin Firebase ni widgets, y cambiar entre memoria y Firestore sin tocar la UI.
2. **¿Cómo se protege una colección por usuario?** En `firestore.rules` se valida `request.auth != null && request.auth.uid == uid`, esquema estricto de campos, montos positivos y auditoría con `request.time`.
3. **¿Por qué un `BLoC` y no `setState`?** Desacopla lógica de estado y efectos asíncronos de la interfaz, facilita pruebas deterministas con `bloc_test`/`mocktail` y permite compartir estado entre pestañas del shell.
4. **¿Qué prueba cubre el error de red?** `test/weather_repository_test.dart`, `test/mocktail_weather_bloc_test.dart` y `test/exchange_repository_test.dart` simulan timeouts, fallos de red y códigos HTTP sin llamadas reales.
5. **¿Cómo se firmó el AAB?** Con un keystore RSA 2048 generado con `keytool`, referenciado por `android/key.properties` (fuera de Git) y leído condicionalmente en `android/app/build.gradle.kts`, compilado con `--obfuscate --split-debug-info=build/symbols`.
6. **¿Qué datos declara la app en Play?** Correo electrónico (autenticación), movimientos financieros (funcionalidad) y ubicación aproximada de Cusco (clima), ninguno compartido con terceros.
7. **¿Qué mejorarías con más tiempo?** Activar los secretos de firma en GitHub Actions para compilar el AAB release automáticamente, ampliar pruebas de integración en dispositivo físico y completar el lanzamiento en Google Play Console.

## 7. Integración continua (Reto 2)

El workflow `.github/workflows/release_ci.yml` define dos etapas en entorno limpio (`ubuntu-latest`):

```text
verify (flutter pub get → flutter analyze → flutter test)
   └─▶ build-release (valida secretos → reconstruye keystore → flutter build appbundle --release --obfuscate → sube artefactos → limpia credenciales)
```

### Secretos requeridos en GitHub Actions (sin valores reales)

| Nombre del secreto | Propósito |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Archivo `android/keystore/wallet-unsaac.jks` codificado en Base64 |
| `ANDROID_STORE_PASSWORD` | Contraseña del almacén de claves |
| `ANDROID_KEY_PASSWORD` | Contraseña de la clave privada |
| `ANDROID_KEY_ALIAS` | Alias del certificado (`wallet-unsaac`) |
| `GOOGLE_SERVICES_JSON_BASE64` *(opcional)* | `android/app/google-services.json` en Base64 (si no está versionado) |

- El job `build-release` **falla explícitamente** si falta algún secreto de firma para impedir generar un AAB firmado con clave `debug`.
- Los artefactos se suben por separado: `wallet-unsaac-release-aab` (retención 14 días) y `wallet-unsaac-debug-symbols` (retención 30 días, acceso restringido; nunca publicar en repositorio público).
- Al finalizar (`if: always()`), el runner elimina `android/key.properties`, `android/keystore/` y `android/app/google-services.json`.
- **Rotación:** si un secreto se compromete, rotar la clave/contraseña, actualizar el secreto en GitHub Settings → Secrets and variables → Actions y documentar el incidente.

## 8. Flavors de entorno: `dev` y `prod` (Reto 3)

Configurados en `android/app/build.gradle.kts` bajo la dimensión `environment`, permitiendo que ambas apps convivan instaladas en el mismo dispositivo:

| Aspecto | `dev` | `prod` |
|---|---|---|
| `applicationId` | `pe.edu.unsaac.wallet_unsaac.dev` | `pe.edu.unsaac.wallet_unsaac` |
| `app_name` (`@string/app_name`) | `Wallet UNSAAC Dev` | `Wallet UNSAAC` |
| `versionNameSuffix` | `-dev` | *(ninguno)* |
| Configuración Firebase | `android/app/src/dev/google-services.json` (proyecto dev o emulador local) | `android/app/src/prod/google-services.json` |
| Variables `--dart-define` | `APP_ENV=dev`, `API_BASE_URL`, `API_KEY` | `APP_ENV=prod`, `API_BASE_URL`, `API_KEY` |

- Plantilla sin secretos: `env.example.json` (los archivos reales `.env`, `env.json`, `env.*.json` quedan excluidos en `.gitignore`).
- **Aislamiento de datos:** usar un proyecto Firebase separado (o el emulador local en `dev`) para impedir que los movimientos de prueba se mezclen con `prod`.

```bash
# Ejecutar en desarrollo
flutter run --flavor dev \
  --dart-define=APP_ENV=dev \
  --dart-define=API_BASE_URL=https://api-dev.ejemplo.local

# Compilar AAB release de producción
flutter build appbundle --release --flavor prod \
  --obfuscate \
  --split-debug-info=build/symbols \
  --dart-define=APP_ENV=prod \
  --dart-define=API_BASE_URL=https://api.ejemplo.local
```
