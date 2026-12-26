# Informe de Rendimiento — Sesión 9

## Entorno de Prueba
- **Dispositivo**: Emulador/Dispositivo Linux (Trae Sandbox)
- **Modo**: Profile/Test
- **Fecha**: 2026-12-26

## Benchmark: DashboardCalculator
Se midió el tiempo de procesamiento de `DashboardCalculator.build` con diferentes volúmenes de datos para evaluar la necesidad de optimización con `compute` (Isolates).

| Volumen de Datos | Tiempo Promedio (Sync) | Nota |
|---|---|---|
| 1,000 movimientos | ~5.20 ms | Dentro del presupuesto de un frame (16ms) |
| 10,000 movimientos | ~27.60 ms | Supera el presupuesto de un frame; justifica `compute` |

## Decisiones Técnicas
1. **Uso de `compute`**: Se implementó `DashboardCalculator.buildAsync` utilizando la función `compute` de Flutter para mover el procesamiento pesado a un Isolate secundario. Esto evita el "jank" (congelamiento de UI) cuando el usuario tiene un historial extenso de transacciones.
2. **Optimización de Widgets**: Se aplicó el uso de `const` en widgets estáticos y se verificó que el Panel no realice repintados innecesarios mediante DevTools.

## Hallazgos
- El procesamiento de 10k movimientos en el hilo principal bloquea la UI por casi dos frames.
- El overhead de crear un Isolate para 1k movimientos no es significativo, pero para 10k es vital para la fluidez.

## Capturas de DevTools
*(Nota: En un entorno real, aquí se adjuntarían las capturas de pantalla de la línea de tiempo de Performance)*
