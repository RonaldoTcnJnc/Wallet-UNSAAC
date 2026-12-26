# Guion de demo E3 — 5 minutos

## Objetivo

Demostrar que Wallet UNSAAC permite iniciar sesión, registrar movimientos y analizar sus indicadores financieros mediante el panel con gráficas.

## Guion cronometrado

1. Problema y usuario — 30 segundos
   - Presentar el problema de seguimiento financiero personal y el estudiante como usuario principal.

2. Inicio de sesión — 20 segundos
   - Mostrar acceso autenticado y persistencia de sesión.

3. Crear o visualizar un movimiento — 40 segundos
   - Crear un ingreso o egreso y explicar que Firestore conserva la fuente financiera.

4. Abrir la pestaña Panel — 20 segundos
   - Mostrar indicadores, filtro y las tres ampliaciones.

5. Explicar indicadores — 30 segundos
   - Mostrar ingresos, egresos, saldo y contador.

6. Cambiar filtros — 30 segundos
   - Seleccionar egresos y un rango de fechas; observar que indicadores y gráficas cambian juntos.

7. Explicar categorías, meses y retos — 30 segundos
   - Circular por categorías, barras mensuales, línea acumulada y comparación mensual.

8. Arquitectura y datos — 60 segundos
   - Explicar dominio puro, `MovementsBloc`, Firestore, REST, `DashboardCalculator` y `fl_chart`.

9. Pruebas y evidencias — 45 segundos
   - Mostrar `flutter analyze`, las 163 pruebas y `docs/sesion8/Evidencias`.

10. Brechas y plan de cierre — 45 segundos
   - Identificar capturas visuales finales, perfil interactivo de runtime y refinamiento visual pendiente.

## Brechas y plan

- Completar capturas visuales reales del panel en web o móvil.
- Ensayar y grabar la demo E3 con cronómetro.
- Ejecutar el panel en modo profile y observar reconstrucciones y trazado de gráficas.
- Validar la exportación CSV en una plataforma con portapapeles disponible.
- Mantener las pruebas verdes y documentar cualquier ajuste posterior.

## Declaración de uso de IA

Declaro que utilicé GitHub Copilot para consulta de documentación, revisión de errores y generación de ejemplos. Las decisiones de diseño, las pruebas y la explicación fueron revisadas y son defendibles por el autor del repositorio.
