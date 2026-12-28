# Wallet UNSAAC — Sesión 6 (D3)

Aplicativo académico de finanzas personales del curso **Desarrollo de Software II**
de la Escuela Profesional de Ingeniería Informática y de Sistemas de la UNSAAC.
Autor: **RonaldoTcnJnc**.

La aplicación usa arquitectura por capas, Material 3, Cubit para el tema y BLoC
para movimientos y autenticación. Firebase Core está configurado para Android y
Web. Firebase Authentication habilita registro e inicio de sesión con correo y
contraseña; sin credenciales configuradas, el proyecto usa repositorios en
memoria para demostración y pruebas.

## Sesión 4: navegación protegida

La aplicación usa GoRouter con rutas declaradas y nombradas. El `AuthBloc` se
adapta mediante `GoRouterRefreshStream` para reevaluar el redirect ante cambios
de sesión. `StatefulNavigationShell` conserva las ramas de billetera y perfil,
mientras el detalle utiliza `/movement/:id`.

- Rutas públicas: `/splash`, `/login`, `/register`.
- Rutas privadas: `/home`, `/profile`, `/settings/:section`, `/movement/:id`.
- Página de error para rutas inexistentes.
- Cierre de sesión protegido por el redirect.
- Nueve pruebas de navegación con repositorio falso.

## Sesión 5: Cloud Firestore

Cuando Firebase está inicializado, `FirestoreWalletRepository` persiste los
movimientos bajo `users/{uid}/transactions/{txId}`. Sin Firebase configurado,
la app conserva el repositorio en memoria. El dominio y la presentación dependen
de `WalletRepository`, no de `cloud_firestore`.

| Campo | Tipo Firestore | Restricción |
|---|---|---|
| `title` | string | No vacío, máximo 120 caracteres |
| `category` | string | Máximo 60 caracteres |
| `amount` | number | Mayor que 0, hasta 1 000 000 |
| `type` | string | `income` o `expense` |
| `date` | timestamp | Convertido desde/hacia `DateTime` por el mapper |
| `deletedAt` | timestamp o null | Opcional; ausente o null significa activo |
| `createdAt` | timestamp | Hora de servidor; inmutable tras crear |
| `updatedAt` | timestamp | Hora de servidor de la última escritura |
| `createdBy` | string | UID autenticado; no modificable |

El ID del movimiento es el ID del documento, no un campo duplicado. El mapper
vive en `lib/features/wallet/data/mappers/` y mantiene Firestore fuera del
dominio. `loadSummary()` realiza una lectura puntual y `watchSummary()` emite el
estado actual y los snapshots posteriores. El repositorio en memoria implementa
el mismo contrato para modo local y pruebas.

`firestore.rules` limita lectura y escritura al UID autenticado de la ruta y
valida los campos del movimiento, `deletedAt` y los metadatos de auditoría.
`firestore.indexes.json` declara el índice compuesto
por tipo ascendente y fecha descendente. El SDK de Firestore mantiene caché
local para lecturas recientes y sincroniza cambios al recuperar conexión; la
caché no reemplaza las reglas del servidor.

Las reglas e índices están configurados en `firebase.json`. El 7 de diciembre
de 2026 se activó Cloud Firestore, se creó la base `(default)` en
`southamerica-west1` (Santiago) y se desplegó `firestore.rules` al proyecto
`wallet-unsaac-bb1b5`. La validación remota y sus límites se documentan abajo.

### Reto 1: consulta por rango mensual

`WalletRepository.watchMonth(month)` emite los movimientos desde el inicio
inclusivo del mes hasta el inicio exclusivo del siguiente mes, ordenados por
fecha descendente. Firestore filtra con `date >= start` y `date < end`; el
repositorio en memoria implementa los mismos límites, incluido el rollover de
diciembre a enero.

Esta consulta usa el índice de campo único de `date`, que Firestore mantiene
automáticamente. El índice compuesto por `type` y `date` queda declarado para
consultas futuras que combinen ambos campos; no es necesario para `watchMonth`.
Las pruebas cubren límites, orden, actualización del stream y cambio de año.

### Reto 2: borrado lógico

`WalletRepository.softDelete(movementId)` marca el movimiento con `deletedAt`
sin borrar el documento ni cambiar su ID. La interfaz de la billetera usa este
flujo; la operación física `removeMovement` se conserva separada. Los resúmenes
y las consultas mensuales solo muestran movimientos activos. En memoria, la
misma operación conserva el registro y publica el nuevo resumen en el stream.

Los documentos previos que no contienen `deletedAt` se consideran activos. Para
mantener esa compatibilidad, Firestore no filtra por `deletedAt` en la consulta:
el repositorio lee los documentos del usuario y filtra los eliminados al
mapearlos. Si el volumen de datos requiere filtrado en servidor, primero se debe
completar una migración que agregue `deletedAt: null` a los documentos antiguos.
El documento eliminado queda retenido y puede recuperarse desde Firestore.

### Reto 3: auditoría de escrituras

En Firestore, la creación asigna `createdAt` y `updatedAt` mediante
`FieldValue.serverTimestamp()` y toma `createdBy` del UID autenticado; los
valores de auditoría que pudiera traer la entidad se ignoran. Al actualizar, el
repositorio usa una transacción que cambia los datos del movimiento y
`updatedAt`, sin escribir `createdAt` ni `createdBy`. El borrado lógico también
renueva `updatedAt`.

Las reglas exigen que en una creación `createdBy` coincida con el UID autenticado
y que ambos timestamps sean `request.time`. En actualizaciones, `createdAt` y
`createdBy` deben conservar sus valores; `updatedAt` debe coincidir con
`request.time`. Así el cliente no puede falsificar el autor ni cambiar el
historial de creación. Los documentos antiguos sin `createdAt` y `createdBy`
siguen siendo legibles; el mapper entrega esos campos como `null` y no inventa
una autoría. Sus actualizaciones mantienen ambos campos ausentes y agregan
`updatedAt`; no se realiza un backfill automático. En Sesión 6 se probaron los
casos principales de autorización y validación localmente y las reglas se
desplegaron al proyecto `wallet-unsaac-bb1b5`.

### Sesión 6: Reto 1, actualización optimista

Al editar un movimiento, `MovementsBloc` muestra de inmediato el cambio en la
lista y mantiene visible un indicador **Sincronizando…** mientras espera al
repositorio. Al confirmar, reconcilia el movimiento con el resultado persistido.
Si la escritura falla, revierte solo ese movimiento al último valor mostrado y
emite un error; no reemplaza el resto del resumen, que puede haber cambiado
mientras la escritura estaba pendiente. Las pruebas de este comportamiento
optimista usan un repositorio controlado; la escritura del repositorio Firestore
se verificó por separado en la integración remota.

### Sesión 6: Reto 2, búsqueda y filtro

La búsqueda combina título y categoría, ignora mayúsculas y espacios al inicio
o al final, y se aplica localmente sobre los movimientos del resumen. Los
`ChoiceChip` de todos, ingresos y egresos se combinan con el texto buscado. Un
resultado sin coincidencias tiene su propio mensaje y limpiar la búsqueda
conserva el filtro de tipo. Esta operación local no requiere un índice de
Firestore; no se añadió una consulta remota.

### Sesión 6: Reto 3, papelera y restauración

Los movimientos eliminados lógicamente conservan su documento e identificador.
La papelera se reconstruye desde `watchTrash()` y filtra `deletedAt != null`;
restaurar escribe `deletedAt: null` y actualiza `updatedAt`, sin modificar
`createdAt` ni `createdBy`. Los movimientos legacy sin `deletedAt` siguen siendo
activos, ya que Firestore consulta por fecha y filtra después en el mapper,
sin excluir documentos por la ausencia del campo. Restaurar no llama a la
operación de borrado físico. La integración remota del repositorio verificó
borrado lógico, papelera, restauración y borrado físico; las capturas visuales
de estos flujos siguen siendo del modo local.

### Sesión 6: CRUD reactivo y validación de reglas

La pantalla principal se suscribe a `watchSummary()` desde `MovementsBloc` y
presenta los estados de carga, error, lista vacía y datos. `BlocConsumer` atiende
mensajes de resultado y reconstruye la interfaz; `BlocSelector` limita las
reconstrucciones de los datos derivados. El formulario modal reutilizable valida
título, categoría y monto para alta y edición. La baja lógica solicita
confirmación antes de ejecutarse. La lista usa `ListView.builder` con claves
estables en sus hijos directos.

Las reglas de Firestore se prueban localmente con Firebase Emulator Suite. El
conjunto cubre la creación por el dueño, la denegación de lectura de la
colección de otro usuario, el rechazo de montos negativos y el rechazo de tipos
desconocidos. Ejecutar con Node.js 24:

```sh
npm ci
npm run test:rules
```

La prueba usa el proyecto de demostración `demo-wallet-unsaac-rules` y el
emulador local; no despliega reglas ni escribe en el proyecto Firebase real.
El registro está en `../Sesion6/Evidencias/firestore_rules_tests.txt`.
La captura de la ejecución, con cuatro pruebas aprobadas, está en
[`docs/evidencias/firestore-rules-tests.png`](docs/evidencias/firestore-rules-tests.png).

#### Verificación remota

En `wallet-unsaac-bb1b5` se desplegaron las reglas y se hizo un smoke test
autenticado con dos cuentas temporales mediante Firebase JS SDK: el dueño pudo
crear, leer, actualizar y borrar su movimiento; el segundo usuario no pudo leer
la colección del primero. Se eliminaron el movimiento y ambas cuentas al
terminar. El registro está en
[`docs/evidencias/firestore-remote-smoke.txt`](docs/evidencias/firestore-remote-smoke.txt).

Además, se ejecutó `FirestoreWalletRepository` directamente en un emulador
Android conectado a Firebase remoto. Para repetirlo se requiere autorización
explícita, un emulador conectado y ejecutar:

```sh
flutter test -d emulator-5554 \
  --dart-define=FIREBASE_REMOTE_TEST=true \
  integration_test/remote_firestore_repository_test.dart
```

La integración cubre alta/lectura, actualización, baja lógica, papelera,
restauración y borrado físico; crea una cuenta temporal y la elimina junto con
el movimiento. El test está opt-in para evitar escrituras remotas accidentales.
El registro está en
[`docs/evidencias/firestore-flutter-remote-integration.txt`](docs/evidencias/firestore-flutter-remote-integration.txt)
y la captura de la ejecución aprobada en
[`docs/evidencias/firestore-flutter-remote-integration.png`](docs/evidencias/firestore-flutter-remote-integration.png).

## Funcionalidad actual

- Resumen con ingresos, egresos y saldo; usa Firestore por usuario cuando está
  conectado y datos de demostración en modo local.
- CRUD mediante `MovementsBloc`, formulario modal validado y baja confirmada.
- Resumen reactivo con `watchSummary()`, y lista principal eficiente con
  `ListView.builder` y claves estables.
- Indicador inline de guardado/sincronización sin ocultar la billetera.
- SnackBar de error con reintento y conservación del contexto anterior.
- Búsqueda y filtros de todos, ingresos y egresos sin modificar el saldo.
- Papelera reactiva con restauración que conserva el identificador original.
- Tema claro, oscuro o del sistema persistido entre ejecuciones.
- Acceso, registro, recuperación, perfil y cierre de sesión.
- Firebase Core inicializado en Android y Web.
- Retos 1–4 de la Sesión 2 y retos 1–4 de la Sesión 3 completados.

## Estado verificado

| Verificación | Resultado |
|---|---|
| Flutter / Dart | Flutter 3.47.9 · Dart 3.13.7 (canal estable) |
| Rama | `sesion-09` |
| `flutter analyze` | Sin observaciones |
| `flutter test` | 180 pruebas aprobadas |
| `npm run test:rules` | 4 pruebas aprobadas en Firestore Emulator |
| Coberura | >80% en lógica de dominio |
| Rendimiento | Optimizado con `compute` para 10k+ movimientos |
| Seguridad | Escaneo de secretos limpio y reglas verificadas |

Las evidencias de la Sesión 4 se encuentran en `../Sesion4/Evidencias/`:
`01_auth_login.png`, `02_flutter_analyze.png`, `03_flutter_test.png` y
`04_git_commits.png`. El informe LaTeX está en `../Sesion4/Informe/`.

## Navegación y matriz de accesos

| Estado | `/login` | `/register` | `/home` | `/profile` | `/settings/:section` | `/movement/:id` | Ruta inválida |
|---|---|---|---|---|---|---|---|
| Sin sesión | Permitido | Permitido | `/login` | `/login` | `/login` | `/login` | Error |
| Con sesión | `/home` | `/home` | Permitido | Permitido | Permitido | Permitido | Error |
| Sesión expirada | `/login` | `/login` | `/login` | `/login` | `/login` | `/login` | Error |

`GoRouterRefreshStream` convierte el stream de `AuthBloc` en `Listenable`. El
redirect se ejecuta ante cambios de autenticación y evita ciclos entre rutas
públicas y privadas.

- `go` sustituye la ubicación actual y permite cambiar de rama.
- `push` conserva una ruta temporal como detalle.
- `pop` vuelve a la ubicación anterior.

### Reto 1: enlace profundo

Android admite el enlace académico `wallet://movement/tx-001`. El intent filter
conecta el esquema `wallet` y el host `movement`, mientras el redirect convierte
el destino a `/movement/tx-001`.

- Con sesión: abre `MovementDetailPage` con el identificador `tx-001`.
- Sin sesión: redirige a `/login` antes de mostrar datos privados.
- Movimiento inexistente: muestra un estado vacío dentro del detalle.
- Web prueba el mismo destino por `/movement/tx-001`; el esquema Android no
  reemplaza rutas HTTPS o dominios reales si se publica fuera de Android.

### Reto 2: sesión expirada

Cuando `authStateChanges()` emite `null` mientras la navegación está en `/profile`
o en otra ruta privada, `GoRouterRefreshStream` notifica al router y el redirect
regresa a `/login`.

- Cierre voluntario: muestra «Sesión cerrada» y no activa `expired`.
- Sesión expirada: muestra «Tu sesión expiró. Vuelve a iniciar sesión» y ofrece
  la acción «Volver a iniciar sesión».
- El redirect responde al estado reactivo; no navega manualmente desde el perfil.
- Firebase administra el token. La aplicación no lo guarda en
  `SharedPreferences`, estados, logs ni archivos locales`.

### Reto 3: ajustes con parámetros

El shell conserva una tercera rama protegida llamada **Ajustes**. La ruta base
`/settings` permite elegir tema, privacidad o cuenta. Las subrutas utilizan
`/settings/:section` y `goNamed` con `pathParameters`.

Secciones válidas:

- `theme`: apariencia de la aplicación.
- `privacy`: control de visualización del saldo.
- `account`: identidad y sesión del usuario.

El parámetro se valida dentro de `SettingsPage`. Una sección inválida muestra
un estado controlado sin rutas internas ni StackTrace. `StatefulNavigationShell`
conserva el estado de Billetera, Perfil y Ajustes al cambiar de rama.

## Requisitos

- Flutter 3.47.8 o superior (canal estable) y Dart 3.13.7 o superior.
- Android Studio con SDK de Android y un emulador con Google Play, o un
  dispositivo físico con depuración USB.
- Node.js/npm, Firebase CLI y FlutterFire CLI para configurar Firebase.
- Git.

## Puesta en marcha

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

`flutter run` abre la app en el dispositivo disponible. Para Web usa
`flutter run -d chrome`. El saldo de demostración es `S/ 1,274.60`.

### Configurar Firebase

El proyecto Firebase usado es `wallet-unsaac-bb1b5`; contiene una app Android
(`pe.edu.unsaac.wallet_unsaac`) y una app Web. Para regenerar la configuración en
un entorno nuevo, inicia sesión con una cuenta de Google autorizada en Firebase y
ejecuta:

```bash
npm install --global firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=wallet-unsaac-bb1b5 --platforms=android,web
```

FlutterFire genera `lib/firebase_options.dart`, registra las aplicaciones que
falten y prepara la configuración Android. Ejecuta `flutter pub get` y luego
`flutter run`; en Android y Web la tarjeta debe mostrar «Firebase: conectado».
El archivo `android/app/google-services.json` es local y está excluido de Git; no
lo agregues al repositorio. La configuración Android y Web se regenera con
`flutterfire configure` cuando sea necesario.

Si cambias el `applicationId` en `android/app/build.gradle.kts`, registra ese
mismo identificador en Firebase Console y vuelve a ejecutar FlutterFire. Firebase
Core no tiene soporte oficial directo de FlutterFire para Linux; esa plataforma
abre en modo local.

### Configurar Firebase Authentication

El proyecto usado es `wallet-unsaac-bb1b5`; contiene una app Android
(`pe.edu.unsaac.wallet_unsaac`) y una app Web.

En Firebase Console habilita el proveedor **Email/Password**:

1. Abre Authentication → Get started.
2. Selecciona Sign-in method.
3. Habilita Email/Password.
4. Verifica el applicationId Android antes de ejecutar la app.

El proveedor de correo y contraseña no necesita SHA-1. Android y Web usan
`Firebase.initializeApp` con `DefaultFirebaseOptions.currentPlatform`. Linux
abre en modo local porque esa plataforma no está incluida oficialmente en las
opciones generadas por FlutterFire.

## Estructura del proyecto

```text
lib/
├── main.dart                         # inicialización y runApp
├── app.dart                          # providers, tema y AuthGate
├── firebase_options.dart             # opciones Android/Web generadas
├── core/
│   ├── config/                       # Firebase bootstrap y estado
│   ├── privacy/                      # PrivacyCubit
│   ├── theme/                        # preferencias y ThemeCubit
│   └── utils/                        # formato de dinero y fechas
└── features/
    ├── auth/
    │   ├── domain/
    │   │   ├── entities/             # AuthUser
    │   │   └── repositories/         # AuthRepository y fallos
    │   ├── data/
    │   │   └── repositories/         # Firebase, memoria y mapper
    │   └── presentation/
    │       ├── bloc/                 # AuthBloc, eventos y estados
    │       ├── pages/                # acceso y registro
    │       ├── auth_gate.dart        # decisión login/billetera
    │       └── auth_validators.dart
    └── wallet/
        ├── domain/                   # Movement, MonthRange, WalletSummary y contrato
        ├── data/
        │   ├── mappers/              # MovementFirestoreMapper
        │   └── repositories/         # memoria y Firestore
        └── presentation/             # BLoC, páginas y widgets

test/
├── auth_bloc_test.dart
├── auth_password_reset_test.dart
├── auth_profile_test.dart
├── auth_session_expiry_test.dart
├── movement_firestore_mapper_test.dart
├── movements_bloc_test.dart
├── navigation_test.dart
├── widget_test.dart
└── ...pruebas de dominio, tema y privacidad
```

Las pruebas están en `test/`. La regla de dependencia es unidireccional:

```text
presentation → domain ← data
```

- `presentation` conoce `domain`, nunca `data`.
- `data` implementa las interfaces de `domain`.
- `domain` no importa Flutter, Firebase ni HTTP.

El diagrama editable está en [`docs/arquitectura.md`](docs/arquitectura.md).

## Flujo de autenticación

La identidad recorre una separación estricta entre interfaz, presentación,
dominio y datos:

```text
AuthPage / AuthGate
  │ envían AuthLoginRequested, AuthRegisterRequested o AuthLogoutRequested
  ▼
AuthBloc
  │ observa authStateChanges()
  ├─ AuthStarted ─────────► Loading ─► Authenticated o Unauthenticated
  ├─ AuthPasswordReset ───► mensaje genérico de recuperación
  ├─ AuthUpdateName ──────► Authenticated con nuevo displayName
  └─ AuthSessionExpired ──► Unauthenticated(expired=true)
  │ llama al contrato
  ▼
AuthRepository
  ├─ FirebaseAuthRepository ───► Firebase Authentication
  └─ InMemoryAuthRepository ──► usuario de demostración
  │
  ▼
AuthGate ─► login/registro o WalletHomePage
```

## Flujo BLoC de movimientos

El flujo de movimientos conserva el diseño dirigido por eventos de la Sesión 2:

```text
Formulario / filtros / acciones de fila
   │ envían MovementsEvent
   ▼
MovementsBloc
  ├─ Started ──────────────► Loading ─► Ready o Failure
  ├─ Added ────────────────► Ready(isSaving=true) ─► Ready(false)
  ├─ Updated / Removed ────► resumen actualizado
  ├─ Cleared ──────────────► historial vacío
  └─ FilterChanged ────────► cambia solo el filtro visible
   │ llama al contrato
   ▼
WalletRepository ─► InMemoryWalletRepository ─► WalletSummary
                     │
                     ▼
                  MovementsReady / MovementsFailure
```

### Eventos y estados

| Tipo | Elementos | Responsabilidad |
|---|---|---|
| Eventos | `MovementsStarted`, `MovementAdded`, `MovementUpdated`, `MovementRemoved`, `MovementsCleared`, `MovementsFilterChanged` | Expresan una intención completa y llevan solo los datos requeridos. Todos son subtipos de la jerarquía sellada `MovementsEvent` y comparan por valor. |
| Estados | `MovementsInitial`, `MovementsLoading`, `MovementsReady`, `MovementsFailure` | Representan situaciones excluyentes. La jerarquía `MovementsState` es sellada y sus valores usan `Equatable`. |
| `MovementsReady` | `summary`, `isSaving`, `filter` | Mantiene los datos del dominio y los indicadores de presentación. `visibleMovements` deriva la lista filtrada sin alterar el resumen ni el saldo. |
| `MovementsFailure` | `message`, `summary`, `filter` | En un fallo de carga inicial no tiene resumen; en un fallo de mutación puede conservar el último resumen para mantener la lista visible. |

`WalletApp` registra `WalletRepository` con `RepositoryProvider` e inyecta el contrato en `MovementsBloc`. La pantalla envía eventos, nunca invoca el repositorio. La carga inicial es la única que reemplaza el contenido con `Loading`; una alta muestra `isSaving` dentro de la lista. Un `BlocListener` informa fallos con SnackBar y reintento.

La página usa `BlocBuilder` con un `switch` exhaustivo para los estados de carga, error y contenido. Su `buildWhen` compara una proyección que no contiene `filter`, así que cambiar el filtro no reconstruye la tarjeta de saldo. `BlocSelector` reconstruye el selector y solo la lista. `ThemeCubit` se conserva como Cubit porque el cambio de tema es un flujo simple independiente.

## Decisiones de diseño

1. **Estado inmutable con `Equatable`.** Los estados de tema, movimientos y
   autenticación permiten comparar valores y evitar reconstrucciones innecesarias.
2. **Tema persistente.** `ThemePreferences` separa el almacenamiento del Cubit;
   los valores ausentes o inválidos vuelven a `ThemeMode.system`.
3. **Repositorio abstracto.** `WalletRepository` aísla la fuente de datos. En
   la Sesión 5 se reemplaza `InMemoryWalletRepository` por Firestore sin tocar
   la pantalla.
4. **Firebase defensivo.** `FirebaseBootstrap` distingue credenciales ausentes,
   inicialización correcta y error. La app nunca se queda en pantalla blanca.
5. **Permiso de Internet en el manifiesto principal.** La plantilla de Flutter
   solo lo declara en `debug` y `profile`; sin el permiso en `main`, un APK de
   release no puede hablar con Firebase ni con una API REST.
6. **AuthGate no desmonta formularios durante la carga.** `buildWhen` conserva
   la pantalla de acceso mientras `AuthLoading` se procesa y evita perder datos.
7. **Sesión persistente administrada por Firebase.** El cliente escucha
   `authStateChanges()` y no guarda contraseñas o tokens en SharedPreferences.
8. **Mensajes seguros ante recuperación.** El resultado es genérico aunque exista
   o no exista el correo, evitando enumeración de cuentas.
9. **Configuración Firebase de cliente.** `lib/firebase_options.dart` contiene
   opciones públicas de cliente generadas por FlutterFire; no contiene claves de
   cuenta de servicio. `google-services.json`, `key.properties` y los almacenes
   de claves se mantienen fuera del repositorio. La autorización de datos debe
   protegerse con reglas de Firebase y restricciones de API.

## Pruebas incluidas

| Archivo | Qué verifica |
|---|---|
| `test/theme_cubit_test.dart` | Estado inicial, ciclo de modos, `setMode` y `useSystemMode`. |
| `test/theme_preferences_test.dart` | Guardar/recuperar, persistencia desde Cubit y fallback ante valores inválidos. |
| `test/wallet_summary_test.dart` | Cálculo de ingresos, egresos y saldo en el dominio. |
| `test/money_format_test.dart` | Formato `S/ 1,274.60` y fechas `dd/mm/aaaa`. |
| `test/in_memory_wallet_repository_test.dart` | Totales, snapshots, cambios del stream, rango mensual, límites y rollover anual. |
| `test/movement_firestore_mapper_test.dart` | Campos Firestore, `Timestamp`, ID del documento y valores seguros ante campos ausentes. |
| `test/movement_entity_test.dart` | `copyWith` conserva la identidad del movimiento. |
| `test/movements_bloc_test.dart` | 18 casos: inicialización, operaciones, fallos, supresión y filtros. |
| `test/navigation_test.dart` | Guardián, sesión, logout, detalle parametrizado y ruta inexistente. |
| `test/widget_test.dart` | Edición, guardado visible, SnackBar/reintento y filtros en UI. |
| `test/privacy_cubit_test.dart` | Visibilidad del saldo e importes en movimientos. |
| `test/auth_bloc_test.dart` | Estado inicial, sesión, acceso, registro, cierre y expiración. |
| `test/auth_password_reset_test.dart` | Recuperación correcta y fallida sin revelar cuentas. |
| `test/auth_profile_test.dart` | Nombre actualizado, conservación del UID y nombre vacío. |
| `test/auth_session_expiry_test.dart` | Diferenciación entre cierre voluntario y sesión expirada. |

## Errores frecuentes

| Síntoma | Causa probable | Solución |
|---|---|---|
| «Firebase: no configurado» | Opciones ausentes para la plataforma | Ejecutar `flutterfire configure` para Android y Web. |
| `FirebaseException: API key not valid` | `applicationId` distinto al registrado | Registrar la app con el mismo `applicationId` y regenerar opciones. |
| La app funciona en debug pero no en release | Falta `INTERNET` en el manifiesto principal | Verificar `android/app/src/main/AndroidManifest.xml`. |
| Firebase no conecta en Linux | FlutterFire no soporta oficialmente Linux | La app funciona en modo local en esa plataforma. |
| Gradle falla por ruta con acentos | Ruta del proyecto con caracteres no ASCII | Mover el proyecto a una ruta ASCII, por ejemplo `~/dev/wallet_unsaac`. |

## Referencias

- Bloc Library. (2026). *Bloc library documentation*. https://bloclibrary.dev/
- Google. (2026). *Flutter documentation*. https://docs.flutter.dev/
- Google. (2026). *Firebase documentation*. https://firebase.google.com/docs
- Google. (2026). *Build and release an Android app*. https://docs.flutter.dev/deployment/android
- Jiménez, A. (s. f.). *Curso de Flutter con Firebase*. Platzi. https://platzi.com/cursos/flutter-firebase/

## Licencia y uso académico

Material elaborado para el curso IF616AIN de la UNSAAC. El código puede usarse
libremente con fines académicos; se agradece citar la fuente.

## Sesión 7, Reto 1: segunda fuente REST

Se agregó ExchangeRate-API como segunda fuente pública sin clave para consultar el tipo de cambio PEN → USD.

- Origen: ExchangeRate-API.
- URL: `https://open.er-api.com/v6/latest/PEN`.
- Documentación y términos: https://www.exchangerate-api.com/docs/free y https://www.exchangerate-api.com/terms.
- Entidad independiente: `ExchangeRate`.
- Contrato independiente: `ExchangeRepository`.
- Mapeo: `ExchangeRateMapper` convierte el JSON en el dominio.
- Comunicación: `http.Client`, `Uri`, timeout de 8 segundos y reintentos acotados.
- Interfaz: `ExchangeCard` con estados inicial, carga, éxito y error.
- Separa completamente la API externa de `MovementsBloc`, `WalletRepository` y Firestore.
- No contiene API keys ni credenciales.

## Sesión 7, Reto 2: caché de la última respuesta

La tarjeta de clima conserva la última respuesta válida mediante `SharedPreferences`.

- Se guardan solamente los campos seguros de `Weather` y la fecha de caché.
- Ante una falla de red, timeout o servidor, se muestra el dato anterior con la marca «Datos en caché · desactualizados».
- Si no existe caché válida, se conserva el estado de error y el botón «Reintentar».
- Una caché corrupta se valida y se elimina sin propagar excepciones.
- No se guardan API keys, tokens de autorización, contraseñas ni datos financieros.
- Las claves de API se reciben mediante `--dart-define`; persistirlas no las protege y puede exponerlas al inspeccionar preferencias.

## Sesión 7, Reto 3: servicio autenticado

El repositorio REST admite una credencial opcional de un proveedor autenticado mediante `String.fromEnvironment`:

```fish
flutter run --dart-define=OPEN_METEO_API_KEY=valor_real
```

- La clave se lee desde `OPEN_METEO_API_KEY` y se envía como `Authorization: Bearer <clave>`.
- La clave no se incluye en el repositorio, README, capturas ni logs.
- Si el servicio exige clave y falta, se presenta un error de credencial sin llamar a la red.
- 401 indica credencial inválida o ausente y no se reintenta automáticamente.
- 403 indica permisos insuficientes y no se reintenta automáticamente.
- Las claves de cliente pueden extraerse de artefactos; se deben restringir por proveedor, cuota, plataforma u origen.
- Para secretos privilegiados se recomienda rotarlos y mantenerlos en un backend, no en Flutter.

## Sesión 7: cierre de D4

### Servicio externo

- Open-Meteo: clima de Cusco mediante `GET https://api.open-meteo.com/v1/forecast`.
- ExchangeRate-API: tipo de cambio PEN → USD mediante `GET https://open.er-api.com/v6/latest/PEN`.
- Las fuentes usan `http.Client`, `Uri`, timeout de 8 segundos y mapeo a entidades independientes.
- Firestore sigue siendo la fuente de verdad financiera; una falla externa no bloquea el CRUD.

### Errores y reintentos

| Condición | Resultado | Reintento automático |
|---|---|---|
| Red o timeout | Mensaje de conexión o espera | Sí, una vez |
| 500+ | Servicio no disponible | Sí, una vez |
| 401 | Credencial inválida o ausente | No |
| 403 | Permisos insuficientes | No |
| 404 | Recurso inexistente | No |
| JSON inválido | Respuesta no válida | No |

Una caché válida permite mostrar el último dato con la marca «desactualizado» ante un fallo transitorio.

### Claves

Una clave se puede inyectar con `--dart-define=OPEN_METEO_API_KEY=...`. No se guarda en código, README real, logs, capturas ni caché. Una clave de cliente puede extraerse de artefactos; se debe restringir, limitar y rotar. Para secretos privilegiados se recomienda un backend.

### Evidencia de servidor

Se probó una URL inválida con:

```fish
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 4405 --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example
```

La prueba confirma que el panel financiero permanece operativo y presenta un estado controlado de error. Restaurar la URL válida permite volver a consultar el clima.

Las capturas y respuestas verificables están en `../Sesion7/Evidencias/`.

### Checklist D4

- [x] `http` en `pubspec.yaml`.
- [x] URI construida con parámetros de consulta.
- [x] Timeout configurado a 8 segundos.
- [x] Códigos HTTP traducidos a errores propios.
- [x] JSON validado y mapeado a dominio.
- [x] `WeatherException` y motivos definidos.
- [x] Reintento automático acotado.
- [x] Botón «Reintentar» en la interfaz.
- [x] Claves gestionadas con `--dart-define`.
- [x] Firestore y API REST desacoplados.
- [x] Pruebas con MockClient, BLoC y tarjeta.
- [x] `flutter analyze` y 135 pruebas en verde.

### Lista de entrega D4

- [x] Servicio externo integrado.
- [x] JSON transformado a dominio.
- [x] Estados de carga, éxito y error.
- [x] Reintento manual y automático acotado.
- [x] Claves con `--dart-define`.
- [x] Servidor apagado documentado.
- [x] Firestore y API desacoplados.
- [x] Pruebas de repositorio, BLoC y tarjeta.
- [x] `flutter analyze` y pruebas en verde.
- [x] README y evidencias preparados.

## Sesión 8: Panel y gráficas

### Arquitectura del dashboard

- `DashboardCalculator` recibe `WalletSummary` y `DashboardFilter` y devuelve `DashboardData`.
- El cálculo está separado de Flutter, `fl_chart`, Firestore y HTTP.
- El panel aplica primero el filtro por tipo y rango de fechas, y después agrega los movimientos.
- `DashboardPage` escucha el mismo `MovementsBloc` usado por la billetera, sin crear otra fuente de datos.
- Las categorías se ordenan de mayor a menor y los meses se presentan en orden cronológico.

### Indicadores y visualizaciones

- Indicadores: ingresos, egresos, saldo y cantidad de movimientos filtrados.
- Filtro por tipo: todos, ingresos o egresos.
- Filtro por rango de fechas con fechas inclusivas.
- `PieChart`: distribución de totales por categoría y leyenda con montos.
- `BarChart`: ingresos y egresos por año-mes, con eje Y desde cero y margen visual.
- Estados de carga, error, vacío y datos válidos.
- Pestaña **Panel** integrada en el shell junto a Billetera, Perfil y Ajustes.

### Dependencia de gráficas

La sesión utiliza una sola librería de visualización:

```yaml
dependencies:
  fl_chart: ^1.3.0
```

### Rendimiento

El panel evita recalcular fuera del cambio de resumen o filtro, pasa datos agregados a las gráficas y no crea controladores dentro de `build`. Las optimizaciones adicionales requieren medición con perfil antes de aplicarse.

### Pruebas

- `test/dashboard_calculator_test.dart`: totales, orden, meses, filtros y resumen vacío.
- `test/dashboard_page_test.dart`: indicadores, gráficas, filtro por egresos, vacío y error.
- Evidencia consolidada: `docs/sesion8/Evidencias/flutter_verify.txt`.

### Verificación actual

| Verificación | Resultado |
|---|---|
| `flutter analyze` | Sin observaciones |
| `flutter test` | 147 pruebas aprobadas |
| Dashboard base | Implementado |
| Navegación Panel | Implementada |
| Evidencias técnicas | Documentadas |
| Compilación profile Web | Verificada |

### Checklist D4/E3

- [x] Servicio REST de Sesión 7 integrado.
- [x] Panel con indicadores.
- [x] Gráfica circular por categoría.
- [x] Gráfico de barras por mes.
- [x] Filtros por tipo y fecha.
- [x] Estados vacío y error.
- [x] Pruebas de cálculo y widget.
- [x] Los tres retos de ampliación implementados.
- [x] `flutter analyze` y 163 pruebas verdes.
- [x] Evidencia de compilación Web profile registrada.
- [ ] Capturas visuales finales del panel.
- [ ] Demo funcional de cinco minutos ensayada.
- [ ] Evidencia interactiva de ejecución en modo runtime profile.
- [x] Brechas y plan de cierre final documentados a continuación.

## Reto 1: saldo acumulado por día

- La serie usa `DailyBalance` y `DashboardCalculator.buildDailyBalance`.
- Los movimientos se filtran primero por tipo y rango activo.
- Las fechas se normalizan al inicio del día y se agrupan por esa fecha.
- El saldo acumulado parte desde cero dentro del período mostrado:

```text
saldoDelDía = saldoAnterior + ingresosDelDía - egresosDelDía
```

- Los días sin movimientos no reciben puntos adicionales; la serie mantiene únicamente los días con movimientos filtrados.

## Reto 2: comparación mensual de egresos

- La comparación usa `ExpenseMonthComparison` y `DashboardCalculator.calculateExpenseMonthComparison`.
- El mes actual es el último mes con datos agregados del rango filtrado.
- El mes anterior se busca por año y mes reales, por lo que enero compara diciembre del año anterior.
- Fórmula: `((egresoActual - egresoAnterior) / egresoAnterior) * 100`.
- Si el mes anterior y el actual son cero, se muestra `0 %` y estado sin cambios.
- Si el mes anterior es cero y aparece gasto actual, se muestra «Nuevo gasto» sin dividir por cero.
- Si no existe mes anterior comparable, se muestra «Sin comparación».
- La tarjeta presenta flechas ascendente, descendente o neutra y no conoce movimientos originales ni Firestore.

## Reto 3: exportación del resumen a CSV

- El botón «Copiar resumen CSV» copia únicamente categorías agregadas y sus totales.
- El contenido usa encabezado `Categoria,Total`, punto decimal y dos decimales.
- Comas, comillas y saltos de línea se escapan conforme al formato CSV.
- No se exportan movimientos individuales, UID, correo, notas, IDs internos, datos bancarios ni secretos.
- El exportador es puro y se encuentra separado de widgets y Firestore.
- El botón se deshabilita cuando el filtro no produce categorías.
- No se usa `share_plus` ni archivos temporales: la acción utiliza el portapapeles de Flutter.

## Cierre D4/E3 de Sesión 8

### Evidencia de perfil

Se verificó una compilación Web en modo profile. La salida está registrada en `docs/sesion8/Evidencias/profile_verify.txt`. No se agregaron optimizaciones especulativas: el panel recalcula solo al cambiar `WalletSummary` o `DashboardFilter`, usa datos agregados y no crea controladores dentro de `build`.

### Guion E3

El guion completo de cinco minutos está en `docs/sesion8/E3_demo_guion.md`. El ensayo debe cubrir problema y usuario, flujo funcional, arquitectura, datos, pruebas y brechas.

### Brechas conocidas

- Completar capturas visuales finales del panel con datos controlados.
- Ensayar y grabar la demo funcional de cinco minutos.
- Ejecutar una medición interactiva de runtime profile además de la compilación profile.
- Verificar la exportación CSV en una plataforma real de portapapeles.

### Declaración de uso de IA

Declaro que utilicé GitHub Copilot para consulta de documentación, revisión de errores y generación de ejemplos. Las decisiones de diseño, las pruebas y la explicación fueron revisadas y son defendibles por el autor del repositorio.

## Sesión 9: Pruebas, rendimiento y seguridad (D5)

### Suite de Pruebas y Cobertura
Se expandió la suite de pruebas a un total de **180 pruebas aprobadas**, incluyendo:
- **Mocktail**: Simulación de `AuthRepository` y `WeatherRepository` para pruebas de BLoC sin dependencias externas.
- **Casos Límite**: Pruebas de saldo negativo, filtros vacíos y manejo de errores de red.
- **Integración**: Flujo crítico (`integration_test/app_test.dart`) que cubre desde el login hasta el panel y perfil.
- **Cobertura**: Reporte generado con `flutter test --coverage`. Ver detalles en [docs/cobertura.md](docs/cobertura.md).

### Rendimiento y Optimización
Se realizó un benchmark del `DashboardCalculator` identificando que el procesamiento de 10,000 movimientos supera los 16ms en el hilo principal.
- **Optimización**: Implementación de `compute` (Isolates) en `buildAsync` para mantener la fluidez de la UI.
- **Perfilado**: Verificación con Flutter DevTools (Performance). Ver [docs/informe_rendimiento.md](docs/informe_rendimiento.md).

### Seguridad y Ofuscación
- **Reglas de Firestore**: Verificadas mediante pruebas automatizadas con `@firebase/rules-unit-testing`.
- **Secretos**: Escaneo de secretos limpio; las API Keys se inyectan mediante `--dart-define`.
- **Ofuscación**: Se configuró el comando de compilación para proteger el binario:
  ```bash
  flutter build apk --obfuscate --split-debug-info=build/symbols
  ```
- **Checklist**: Ver informe completo en [docs/seguridad.md](docs/seguridad.md).

### Retos de Ampliación S9
- **Reto 1 (Reglas Automatizadas)**: Suite en Node.js usando el emulador local. Ejecutar con `npm run test:rules`.
- **Reto 2 (Benchmark de Cálculo)**: Script `test/dashboard_benchmark_test.dart` que compara tiempos Sync vs Isolate.
- **Reto 3 (Escaneo de Secretos)**: Auditoría de historial y configuración defensiva en `api_config.dart`.

## Sesión 10: Publicación en Google Play y cierre (E4)

**Versión:** `10.0.0+10` (`versionName: 10.0.0`, `versionCode: 10`) · **Rama:** `sesion-10`

El proyecto quedó técnicamente preparado para publicación en Google Play Console, sin realizar un lanzamiento oficial en tienda pública (no se generaron claves definitivas ni se subieron secretos al repositorio).

### Archivos y configuración preparados
- `pubspec.yaml`: versionado actualizado a `10.0.0+10`.
- `android/key.properties.example`: plantilla de credenciales de firma (fuera de Git).
- `android/app/build.gradle.kts`: firma `release` condicional leyendo `android/key.properties` (usa `debug` en entorno local si no existe).
- `.gitignore`: excluye `android/key.properties`, `android/keystore/`, `key.properties`, `*.jks`, `*.keystore` y `/build/` (incluidos `build/symbols/`).
- Documentación y entregables E4 en `docs/`:
  - [Guía de publicación](docs/publicacion.md)
  - [Checklist de publicación y E4](docs/checklist_publicacion.md)
  - [Manual de usuario](docs/manual_usuario.md)
  - [Manual técnico](docs/manual_tecnico.md)
  - [Guion del video E4 (3–5 min)](docs/guion_video.md)
  - [Estructura del póster final](docs/poster.md)

### Comandos de build y verificación

```bash
# 1. Análisis y pruebas
flutter analyze
flutter test

# 2. Compilar AAB release ofuscado
flutter clean
flutter pub get
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/symbols

# 3. Verificar AAB y generar APK universal con bundletool
bundletool build-apks \
  --bundle=build/app/outputs/bundle/release/app-release.aab \
  --output=build/wallet.apks \
  --mode=universal
bundletool install-apks --apks=build/wallet.apks
```

### Verificación real ejecutada (2026-12-27)

| Verificación | Resultado |
|---|---|
| `flutter analyze` | `No issues found!` (se corrigieron 2 *warnings* heredados) |
| `flutter test` | `182` pruebas aprobadas (`+182: All tests passed!`) |
| `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` | Generado `build/app/outputs/bundle/release/app-release.aab` (54.5 MB / 52 MiB, firma `Android Debug` local por ausencia intencional de `key.properties`) |
| Símbolos de ofuscación | `build/symbols/` generado (`arm64`, `arm`, `x64`; total 9.3 MB; excluido de Git) |

### ¿Qué falta para publicar oficialmente en Google Play?
1. Generar y respaldar el keystore definitivo (`android/keystore/wallet-unsaac.jks`) fuera del repositorio.
2. Crear `android/key.properties` local desde `android/key.properties.example`, recompilar el AAB para firmarlo con la clave `release` definitiva y resguardar `build/symbols/` en almacenamiento privado.
3. Verificar el AAB firmado con `bundletool` e instalar el APK universal en un dispositivo real/emulador.
4. Disponer de una cuenta de desarrollador de Google Play Console y publicar una URL de política de privacidad.
5. Completar la ficha de tienda (ícono `512 × 512`, gráfico destacado `1024 × 500`, capturas reales sin datos personales, correo de contacto), Seguridad de datos y Clasificación de contenido.
6. Subir el AAB a la pista de prueba interna/cerrada, invitar testers, verificar la instalación desde Play y enviar a revisión si se pasa a producción.
7. Grabar y enlazar el video E4 (no listado) y exportar el póster final con códigos QR escaneables.

### Retos de ampliación S10
- **Reto 1 (Publicación pública controlada):** cumplimiento previo, accesos para revisor, lanzamiento gradual y plantilla de tiempos de revisión en [docs/publicacion.md](docs/publicacion.md).
- **Reto 2 (Integración continua):** workflow `.github/workflows/release_ci.yml` (`analyze` → `test` → build AAB ofuscado con artefactos/símbolos privados y limpieza de secretos); ver [docs/manual_tecnico.md](docs/manual_tecnico.md).
- **Reto 3 (Flavors de entorno):** flavors `dev` (`pe.edu.unsaac.wallet_unsaac.dev`) y `prod` (`pe.edu.unsaac.wallet_unsaac`) en `android/app/build.gradle.kts`, `@string/app_name`, `APP_ENV`/`API_BASE_URL`/`API_KEY` vía `--dart-define` y plantilla `env.example.json`.

### Declaración de uso de IA

> Declaro que utilicé Antigravity (Gemini) para consulta de documentación, revisión de errores, estructuración de documentación y preparación de la configuración de firma. Las decisiones de diseño, la revisión del código, las pruebas y la explicación son propias. Puedo defender cualquier línea del repositorio.

