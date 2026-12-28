# Guion del video de demostración — E4 (3 a 5 minutos)

**Proyecto:** Wallet UNSAAC (`10.0.0+10`)  
**Enlace del video:** *(subir como **no listado** en YouTube/Drive y reemplazar aquí)*  
**Duración objetivo:** 4:30 minutos

> **Regla de privacidad:** No mostrar contraseñas reales, correos personales, `android/key.properties`, el archivo `.jks` ni datos reales de estudiantes durante la grabación.

| Bloque | Tiempo | Qué mostrar en pantalla | Puntos clave a explicar |
|---|---:|---|---|
| 1. Problema y usuario | 0:00 – 0:30 | Portada breve o pantalla inicial de Wallet UNSAAC | Dificultad de los estudiantes para registrar y analizar sus ingresos/egresos; público objetivo y propuesta de valor. |
| 2. Acceso | 0:30 – 1:00 | `/splash` → `/login` → `/home` | Autenticación con `AuthBloc` y protección de rutas mediante `GoRouter`. |
| 3. CRUD de movimientos | 1:00 – 1:50 | Billetera, formulario, detalle y Papelera | Crear un ingreso/egreso, editarlo (actualización optimista), borrarlo lógicamente y restaurarlo desde `/home/trash`. |
| 4. Clima y tipo de cambio | 1:50 – 2:20 | Tarjetas de Clima (Cusco) y Tipo de cambio | Consumo REST separado del modelo financiero, caché local y manejo de error/reintento. |
| 5. Panel y gráficas | 2:20 – 3:10 | Pestaña **Panel** | Indicadores, filtros por tipo y fecha, `PieChart`, `BarChart`, `LineChart` (saldo acumulado), comparación mensual y botón CSV. |
| 6. Arquitectura, pruebas y publicación | 3:10 – 4:10 | Estructura `lib/`, salida de `flutter test`, `build.gradle.kts` y Play Console / `bundletool` | Arquitectura por capas, reglas de Firestore, **182 pruebas aprobadas**, firma release condicional, versionado `10.0.0+10` y pista interna. |
| 7. Brechas y cierre | 4:10 – 4:30 | Checklist E4 y pantalla final | Aprendizajes principales, brechas pendientes (CI, flavors, publicación pública opcional) y cierre. |

## Lista previa a grabar

- [ ] Usar cuenta de demostración sin datos personales.
- [ ] Verificar que la app compile y responda con fluidez.
- [ ] Cerrar pestañas o notificaciones con correos/tokens.
- [ ] Revisar audio claro y duración entre 3 y 5 minutos.
- [ ] Subir el video como **no listado** y comprobar que el enlace abre sin permisos especiales.
