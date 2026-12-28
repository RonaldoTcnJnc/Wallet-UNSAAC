# Estructura del póster final — Wallet UNSAAC (E4)

Diseño pensado para ser legible a **un metro de distancia**, priorizando jerarquía visual, diagramas claros y capturas reales sin datos personales.

## Distribución sugerida (A1 / vertical o horizontal)

### Encabezado
- **Logo UNSAAC** · Escuela Profesional de Ingeniería Informática y de Sistemas
- **Título:** Wallet UNSAAC — Gestión financiera personal para estudiantes
- **Subtítulo:** Desarrollo de Software II (IF616BIN) · Semestre 2026-II · Versión `10.0.0+10`
- **Autor(es) y docente:** *(completar antes de imprimir)*

### Columna 1 — Problema, usuario y solución
- **Problema:** falta de control sencillo y visual de ingresos y egresos cotidianos en estudiantes universitarios.
- **Usuario objetivo:** estudiantes de pregrado (UNSAAC).
- **Solución:** app móvil con autenticación, CRUD reactivo por usuario, consulta informativa (clima de Cusco y tipo de cambio) y panel analítico con filtros y gráficas.

### Columna 2 — Arquitectura y tecnologías
- **Diagrama resumido:** `Presentación (Flutter + BLoC/Cubit + GoRouter)` → `Dominio (Dart puro + DashboardCalculator)` ← `Datos (Firestore + REST + Caché local)`
- **Stack:** Flutter 3.47.8 · Dart 3.13.7 · Firebase Auth · Cloud Firestore · `fl_chart` · Open-Meteo REST · Material 3.
- **Seguridad:** aislamiento por `uid` en `firestore.rules`, validación de esquemas y auditoría, `--dart-define` para configuración, firma release con keystore externo y ofuscación (`--split-debug-info`).

### Columna 3 — Evidencias y métricas
- **Capturas reales (sin datos personales):**
  1. Pantalla de acceso / Billetera con movimientos.
  2. Panel con indicadores, gráfico circular, barras y saldo acumulado.
  3. Evidencia de pista interna en Play Console o verificación del AAB con `bundletool`.
- **Resultados de calidad:**
  - `182` pruebas aprobadas (unitarias, BLoC con `mocktail`, widgets y casos límite).
  - Prueba de integración del flujo crítico (`integration_test/app_test.dart`).
  - Pruebas automatizadas de reglas Firestore (`@firebase/rules-unit-testing`).
  - Benchmark de cálculo: `6.40 ms` (1,000 mov.) / `24.90 ms` (10,000 mov., optimizado con `compute`).

### Pie — Aprendizajes, brechas y QR
- **Aprendizajes:** separación de capas, pruebas deterministas, reglas de seguridad en servidor y flujo profesional de firma/publicación Android.
- **Trabajo futuro:** CI/CD automatizado, flavors `dev`/`prod` y publicación pública gradual en Google Play.
- **Códigos QR (sin enlaces con credenciales):**
  - QR 1: Repositorio GitHub del proyecto.
  - QR 2: Video de demostración E4 (no listado).

## Revisión antes de exportar
- [ ] Sin correos personales, contraseñas ni claves en capturas o textos.
- [ ] Tipografía grande y buen contraste (legible a 1 m).
- [ ] QR escaneables desde teléfono.
- [ ] Enlace/PDF del póster referenciado en `README.md`.
