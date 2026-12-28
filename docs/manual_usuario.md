# Manual de usuario — Wallet UNSAAC

**Versión:** `10.0.0+10`  
**Curso:** Desarrollo de Software II — UNSAAC

Wallet UNSAAC es una aplicación móvil de finanzas personales diseñada para estudiantes universitarios. Permite registrar ingresos y egresos, consultar indicadores y gráficas, revisar el clima de Cusco y ver un tipo de cambio referencial.

---

## 1. Acceso y cuenta

1. Al abrir la aplicación, verás la pantalla de **Inicio** (`Splash`).
2. Si no tienes sesión activa, serás dirigido a **Iniciar sesión**:
   - Ingresa tu correo electrónico y contraseña registrados.
   - Si no tienes cuenta, selecciona **Registrarse** para crear una nueva.
   - Si olvidaste tu contraseña, utiliza la opción de recuperación.
3. En **Perfil** puedes consultar tus datos de usuario, actualizar tu nombre visible y cerrar sesión de forma segura.

> En modo local sin configuración de Firebase, la aplicación inicia con datos de demostración para fines académicos.

## 2. Billetera (gestión de movimientos)

En la pestaña **Billetera** puedes:

- Ver tu **saldo actual**, ingresos y egresos totales.
- Ocultar o mostrar montos con el **modo privacidad**.
- Consultar la lista de movimientos activos y filtrar/buscar según corresponda.
- **Registrar un movimiento**: pulsa el botón para añadir un ingreso o egreso completando título, categoría, monto (mayor a 0) y fecha.
- **Ver detalle y editar**: selecciona cualquier movimiento para abrir su vista de detalle o modificar sus datos. La actualización se refleja de inmediato mientras se sincroniza.
- **Eliminar (borrado lógico)**: al eliminar un movimiento, este se envía a la **Papelera** (`/home/trash`) sin perderse definitivamente.
- **Restaurar**: desde la Papelera puedes restaurar un movimiento eliminado para que vuelva a aparecer en tus cálculos y listas.

## 3. Clima y tipo de cambio

Dentro de la aplicación se integran dos consultas informativas externas (independientes del saldo financiero):

- **Clima (Cusco):** muestra la información meteorológica actual obtenida desde Open-Meteo. Si falla la red o hay tiempo de espera agotado, la app reintenta y, si existe una respuesta previa guardada, muestra el último valor en caché.
- **Tipo de cambio:** consulta referencial mediante servicio REST separado del modelo financiero.

Si no hay conexión, ambos módulos muestran un mensaje claro de error y un botón para **Reintentar**.

## 4. Panel y gráficas

En la pestaña **Panel** puedes analizar tus finanzas con filtros sincronizados:

- **Indicadores:** ingresos, egresos, saldo y cantidad de movimientos filtrados.
- **Filtros:** selecciona tipo (**Todos**, **Ingresos**, **Egresos**) y un **rango de fechas** inclusivo (desde / hasta).
- **Gráfico circular (PieChart):** distribución de montos por categoría con leyenda.
- **Gráfico de barras (BarChart):** comparación mensual de ingresos y egresos.
- **Saldo acumulado (LineChart):** evolución diaria del saldo acumulado dentro del período filtrado.
- **Comparación mensual de egresos:** variación porcentual respecto al mes anterior comparable.
- **Exportar resumen CSV:** el botón **Copiar resumen CSV** copia al portapapeles únicamente categorías agregadas y totales (sin datos personales).

Si el filtro no encuentra movimientos, el panel muestra un estado vacío sin errores ni cifras falsas.

## 5. Ajustes y apariencia

En la pestaña **Ajustes** puedes:

- Cambiar entre **modo claro**, **modo oscuro** o tema del sistema.
- Personalizar el color semilla del tema Material 3.
- La preferencia se conserva localmente al volver a abrir la aplicación.

## 6. Problemas frecuentes

| Problema | Qué hacer |
|---|---|
| No puedo iniciar sesión | Verifica que tu correo y contraseña sean correctos y que tengas conexión a Internet. |
| No aparecen mis cambios | Revisa tu conexión; la app sincroniza con Firestore y muestra el estado si ocurre un error. |
| Eliminé un movimiento por error | Ve a la **Papelera** desde Billetera y restáuralo. |
| No carga el clima o el tipo de cambio | Verifica tu acceso a Internet y pulsa **Reintentar**. |
| El panel aparece vacío | Amplía el rango de fechas o cambia el filtro de tipo a **Todos**. |
| Los montos aparecen ocultos | Desactiva el ícono de privacidad (ojo) en la tarjeta de saldo. |
