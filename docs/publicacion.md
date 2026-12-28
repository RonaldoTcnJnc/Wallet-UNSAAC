# Guía de publicación — Wallet UNSAAC (Sesión 10)

Esta guía documenta el flujo completo para firmar, versionar, compilar, verificar y distribuir **Wallet UNSAAC** en la pista de prueba interna de Google Play Console.

> **Alcance académico:** La publicación pública en Google Play requiere una cuenta de desarrollador con costo. Para la evaluación del curso (**E4**) es suficiente el **AAB firmado con clave release** y la **pista de prueba interna**.

## 1. Versionado (`pubspec.yaml`)

```yaml
version: 10.0.0+10
```

- `versionName` (`10.0.0`): versión visible para el usuario (SemVer: corrección `10.0.1`, funcionalidad compatible `10.1.0`, cambio incompatible `11.0.0`).
- `versionCode` (`10`): entero creciente que Google Play utiliza para ordenar versiones.
- **Regla crítica:** nunca reutilices ni reduzcas un `versionCode`. Si Play rechaza una subida, corrige e incrementa el número.

## 2. Almacén de claves (keystore)

Genera el almacén de claves fuera de Git (asegúrate de crear antes `android/keystore/`):

```bash
mkdir -p android/keystore
keytool -genkey -v \
  -keystore android/keystore/wallet-unsaac.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias wallet-unsaac
```

- Guarda una copia del archivo `.jks` y las contraseñas en un gestor seguro, con respaldo fuera del equipo.
- Si el keystore se pierde, no podrás publicar actualizaciones con la misma firma.
- Si se filtra, un tercero podría firmar actualizaciones maliciosas: rota la clave, contacta a Play Console y documenta el incidente (no basta con borrarlo del último commit).

## 3. Credenciales locales (`android/key.properties`)

Copia la plantilla versionada `android/key.properties.example` como `android/key.properties` y completa los valores reales:

```properties
storePassword=TU_STORE_PASSWORD
keyPassword=TU_KEY_PASSWORD
keyAlias=wallet-unsaac
storeFile=../keystore/wallet-unsaac.jks
```

- `storeFile` se resuelve de forma relativa a `android/app/`, no a la raíz del repositorio.
- `.gitignore` excluye `android/key.properties`, `android/keystore/`, `*.jks`, `*.keystore` y `/build/` (incluidos los símbolos de ofuscación).

## 4. Firma condicional en Gradle

En `android/app/build.gradle.kts`, la configuración `release` carga `android/key.properties` si existe; si no existe, usa `debug` únicamente para no bloquear el desarrollo local. **Nunca publiques en Google Play un AAB firmado con clave `debug`.**

## 5. Compilar el AAB ofuscado

```bash
flutter clean
flutter pub get
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/symbols
```

- **AAB:** `build/app/outputs/bundle/release/app-release.aab`
- **Símbolos:** `build/symbols/` — **no subir al repositorio público**, conservar en un lugar seguro para desofuscar *stack traces* de producción.

## 6. Verificar el AAB con `bundletool`

Un archivo `.aab` no se instala directamente en un dispositivo; usa `bundletool` para generar un APK universal y probarlo localmente:

```bash
bundletool build-apks \
  --bundle=build/app/outputs/bundle/release/app-release.aab \
  --output=build/wallet.apks \
  --mode=universal

bundletool install-apks --apks=build/wallet.apks
```

Prueba el flujo crítico completo en dispositivo o emulador: acceso, creación/edición/borrado lógico de movimientos, consulta de clima, tipo de cambio, panel con gráficas y cierre de sesión.

## 7. Configuración en Google Play Console

### 7.1 Crear app y ficha de la aplicación
- Nombre: `Wallet UNSAAC`
- Idioma predeterminado: Español
- Formato: App (gratuita)
- Categoría: Finanzas
- Ficha: descripción corta y larga claras, ícono **512 × 512**, gráfico destacado **1024 × 500**, capturas reales sin datos personales, correo de contacto y política de privacidad (si se publica).
- Verificar que `targetSdk` cumpla el requisito vigente de Google Play.

### 7.2 Seguridad de los datos (Data safety)

| Dato | Uso | ¿Compartido? |
|---|---|---|
| Correo electrónico | Autenticación | No |
| Movimientos financieros | Funcionalidad de la app | No |
| Ubicación aproximada (Cusco) | Consulta de clima | No |

La declaración debe coincidir exactamente con el comportamiento real de la aplicación y la política de privacidad.

### 7.3 Clasificación de contenido
Completa el cuestionario de clasificación con veracidad (app de finanzas personales sin contenido sensible).

### 7.4 Pista de prueba interna
1. Ir a **Pruebas → Prueba interna**.
2. Crear una nueva versión y subir `app-release.aab` firmado con release.
3. Agregar testers por correo electrónico.
4. Compartir el enlace de invitación e instalar desde Google Play.
5. Verificar el flujo completo y guardar capturas de la pista interna y de la app instalada (sin correos personales visibles).

## 8. Errores frecuentes y soluciones

| Error / situación | Causa habitual | Solución |
|---|---|---|
| `Keystore file not found` | Ruta `storeFile` relativa a la raíz en vez de `android/app/` | Usar `storeFile=../keystore/wallet-unsaac.jks` |
| Play rechaza por `versionCode` | Se reutilizó o redujo el número | Incrementar el sufijo `+N` en `pubspec.yaml` y recompilar |
| Play rechaza la firma (`debug` o distinta) | `android/key.properties` ausente o keystore equivocado | Confirmar que existe `key.properties` y apunta al keystore correcto |
| No se puede instalar `.aab` directo | El AAB es formato de distribución en tienda | Generar APK universal con `bundletool` o instalar desde pista interna |
| *Stack trace* ilegible en producción | Build ofuscado sin símbolos | Conservar `build/symbols/` correspondiente a cada versión |
| Falla al consultar Firebase/REST en release | Falta permiso `INTERNET` | Ya declarado en `android/app/src/main/AndroidManifest.xml` |

## 9. Qué NO se publica en Git ni en capturas

- Keystore (`.jks`, `.keystore`), contraseñas ni `android/key.properties`.
- `build/symbols/` en un repositorio público.
- Datos reales de estudiantes ni correos personales en capturas, video o póster.
- Credenciales de servicio (`serviceAccountKey.json`) ni `google-services.json`.

## 10. Qué falta para publicar oficialmente en Google Play

El proyecto quedó técnicamente **preparado** (`version: 10.0.0+10`, plantilla `android/key.properties.example`, firma release condicional en `android/app/build.gradle.kts`, exclusiones en `.gitignore`, manuales y guiones E4). Para realizar una **publicación oficial real** en Google Play únicamente falta completar:

1. **Generar y respaldar el keystore definitivo** (`android/keystore/wallet-unsaac.jks`) con contraseñas fuertes fuera del repositorio.
2. **Crear `android/key.properties`** local (desde `android/key.properties.example`) y recompilar el AAB para que quede firmado con la clave `release` definitiva (no con la firma `debug` de verificación).
3. **Verificar el AAB firmado con `bundletool`** e instalar el APK universal generado en un dispositivo físico/emulador para prueba de humo final.
4. **Resguardar `build/symbols/`** de la versión publicada en almacenamiento privado (nunca en GitHub público).
5. **Contar con una cuenta de desarrollador de Google Play Console** activa (registro con pago único y verificación de identidad).
6. **Preparar los recursos gráficos y legales de la ficha:** ícono `512 × 512`, gráfico destacado `1024 × 500`, capturas reales sin datos personales, correo de contacto público y **URL de política de privacidad** accesible.
7. **Completar los cuestionarios de consola:** Seguridad de los datos (correo, movimientos, ubicación aproximada de Cusco — ninguno compartido), Clasificación de contenido y declaraciones de `targetSdk`/público objetivo.
8. **Subir `app-release.aab` a la pista de prueba interna** (o cerrada), invitar testers, instalar desde Google Play y verificar que las reglas de Firestore estén desplegadas.
9. **Enviar a revisión de Google Play** (demora horas o días) si se desea pasar a producción pública, y verificar la ausencia de *crashes* en Android Vitals.
10. **Cerrar evidencias multimedia de E4:** grabar y enlazar el video (3–5 min, no listado) y exportar el póster final con códigos QR escaneables.

## 11. Reto 1: Publicación pública controlada (Avanzado)

> **Estado:** Procedimiento, cumplimiento previo y plantilla de trazabilidad documentados. El envío efectivo a revisión y los tiempos reales quedan **pendientes** de ejecutarse en una cuenta de Google Play Console activa (no se registran aprobaciones ni fechas ficticias).

### 11.1 Cumplimiento previo a revisión
- **Nivel de API objetivo:** `targetSdk` toma `flutter.targetSdkVersion`; verificar que cumpla el requisito vigente de Google Play antes de subir la versión.
- **Ficha de tienda:** nombre (`Wallet UNSAAC`), descripción corta y larga fieles a la funcionalidad real, ícono `512 × 512`, gráfico destacado `1024 × 500`, capturas reales sin datos personales y correo de contacto del equipo.
- **Coherencia de privacidad:** la tabla de **Seguridad de los datos** (correo, movimientos financieros, ubicación aproximada de Cusco; ninguno compartido), la **Clasificación de contenido**, el comportamiento real de la app y la URL de **política de privacidad** deben coincidir sin contradicciones.
- **Sin datos reales ni secretos:** prohibido subir contraseñas, tokens, `android/key.properties`, `.jks` ni movimientos reales de estudiantes.

### 11.2 Accesos y declaraciones para el revisor
- Si el flujo requiere iniciar sesión, proporcionar en Play Console (**Acceso a la aplicación**) una cuenta de prueba dedicada, con datos ficticios y sin privilegios administrativos.
- Responder con veracidad las declaraciones de anuncios, público objetivo, permisos (`INTERNET`) y categoría financiera.

### 11.3 Estrategia de lanzamiento controlado
1. Subir el AAB firmado con clave `release` a una **pista de prueba cerrada** (grupo reducido de testers autorizados).
2. Validar instalación desde Play, login, CRUD de movimientos, clima, tipo de cambio, panel y cierre de sesión.
3. Si se aprueba y se decide pasar a producción, iniciar con despliegue gradual (**rollout controlado**) antes de abrir al 100 %.
4. Monitorear **Android Vitals** (tasa de *crashes* y ANRs) y verificar que `firestore.rules` esté desplegado.

### 11.4 Registro de tiempos de revisión (plantilla para completar en consola)

| Hito | Fecha / hora (local) | Estado / observación |
|---|---|---|
| Subida de AAB a pista cerrada | *(pendiente)* | Versión `10.0.0+10` firmada con release |
| Envío a revisión de Play | *(pendiente)* | Adjuntar cuenta de prueba y política de privacidad |
| Observaciones / rechazos | *(pendiente)* | Registrar motivo y corrección si ocurre |
| Aprobación de revisión | *(pendiente)* | Calcular tiempo total (horas/días) |
| Instalación verificada por grupo cerrado | *(pendiente)* | Adjuntar captura sin correos personales |

### 11.5 Lecciones clave
- La revisión de Google Play puede tardar desde horas hasta varios días; **nunca debe agendarse para el mismo día de entrega**.
- La coherencia entre **Seguridad de datos**, política de privacidad y comportamiento real evita los rechazos más frecuentes.
