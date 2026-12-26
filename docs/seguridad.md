# Informe de Seguridad — Sesión 9

## Auditoría de Secretos (Reto 3)
Se realizó un escaneo proactivo de secretos en el código fuente y la configuración del proyecto.

- **Hallazgos**: "No leaks detected".
- **Herramienta**: Escaneo manual de patrones y revisión de historial.
- **Medidas Preventivas**:
  - `ApiConfig` utiliza `String.fromEnvironment` para inyectar llaves en tiempo de compilación.
  - `.gitignore` incluye correctamente `google-services.json`, `key.properties` y otros archivos sensibles.

## Reglas de Seguridad de Firestore (Reto 1)
Las reglas han sido verificadas mediante pruebas automatizadas con `@firebase/rules-unit-testing`.

| Caso de Prueba | Resultado |
|---|---|
| Creación por dueño | Éxito |
| Lectura por otro usuario | Denegado |
| Monto negativo | Rechazado |
| Tipo inválido | Rechazado |

## Checklist de Seguridad D5
- [x] Reglas de Firestore restringen acceso por `uid`.
- [x] Validación de tipos y esquemas en el servidor (Firestore Rules).
- [x] Uso de variables de entorno para API Keys.
- [x] Ofuscación configurada para compilación de producción.
- [x] `.gitignore` configurado para evitar fugas de credenciales.

## Recomendaciones
- Rotar las API Keys si se sospecha que el entorno de desarrollo local ha sido comprometido.
- Implementar escaneo de secretos en cada commit (pre-commit hook con gitleaks).
