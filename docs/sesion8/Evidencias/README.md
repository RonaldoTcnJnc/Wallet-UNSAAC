# Evidencias de la Sesión 8

## Verificación técnica

- `flutter_verify.txt`: salida consolidada de `flutter analyze` y `flutter test`.
- Resultado registrado: análisis sin observaciones y 147 pruebas aprobadas.

## Implementación documentada

La evidencia técnica corresponde a:

- dependencia `fl_chart: ^1.3.0`;
- entidades `CategoryTotal`, `MonthlyTotal` y `DashboardData`;
- filtro `DashboardFilter` por tipo y rango de fechas;
- calculadora `DashboardCalculator` en el dominio;
- `DashboardPage` con indicadores y gráficas;
- gráfico circular por categoría;
- gráfico de barras por ingreso y egreso mensual;
- pestaña Panel en el shell;
- pruebas unitarias de la calculadora y pruebas de widget del panel.

## Reto 1

- Serie de `DailyBalance` calculada en el dominio.
- Agrupación diaria normalizada y saldo acumulado desde cero dentro del período.
- `LineChart` integrado al panel con estado vacío.
- Pruebas unitarias para serie vacía, acumulado diario, misma fecha y rango.

## Reto 2

- Comparación porcentual de egresos con el mes anterior.
- Enero comparado correctamente con diciembre del año anterior.
- Casos de cero, nuevo gasto, aumento, reducción y sin cambios cubiertos por pruebas.
- Tarjeta visual con flecha y estado sin comparación.

## Reto 3

- Exportador puro de categorías agregadas a CSV.
- Copia al portapapeles desde la interfaz del panel.
- Escape probado para comas, comillas y saltos de línea.
- Estado vacío deshabilita la exportación.
- No se exportan datos personales ni movimientos individuales.

## Cierre D4/E3

- `profile_verify.txt`: compilación Web en modo profile.
- `../E3_demo_guion.md`: guion cronometrado de cinco minutos y plan de brechas.
- La compilación profile verifica que el proyecto puede construir el dashboard con los tres retos.

## Alcance de esta evidencia

Este registro documenta la implementación base de Sesión 8. Los capturas visuales y las evidencias de demo E3 pueden agregarse después de ejecutar la aplicación en un entorno gráfico.

No se incluyen capturas que puedan exponer datos personales, identificadores de usuario, credenciales o respuestas privadas de servicios.
