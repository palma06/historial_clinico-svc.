# Verificación local de EV3

Resultados de la ejecución del 28 de noviembre de 2026 con Java 21 y Maven 3.9.11.

| Verificación | Resultado observado |
|---|---|
| `mvn -B verify` | 20 pruebas, 0 fallos, 0 errores y 0 omitidas. El gate JaCoCo aprobó con 100,00 % de cobertura de líneas. En el entorno Windows de verificación se precargó el agente de Mockito con `JAVA_TOOL_OPTIONS`. |
| API del JAR | `GET /api/expedientes` devolvió HTTP 200 y `[]` con H2 recién iniciada. |
| Disponibilidad | `GET /actuator/health/readiness` devolvió `{"status":"UP"}` en el puerto de gestión. |
| Instrumentación | `/actuator/prometheus` expuso `http_server_requests_seconds_count` con método GET, ruta `/api/expedientes`, estado 200 y valor 1. |
| Logs | Stdout registró `http_request route=/api/expedientes status=200`. |
| Auditoría de credenciales | Código de salida 0 en la rama EV3 y 1 en `demo/ev3-secreto`. La salida identificó `credencial-demo.txt` sin revelar su contenido. |
| Política de CVE | El script devolvió 1 con un informe Trivy simulado que contenía una CVE crítica y 0 con un informe sin hallazgos. |
| Configuración | Actionlint validó el workflow. También se leyeron los manifiestos YAML y el JSON de Grafana. |

El resultado de Trivy sobre la imagen real, el estado `Skipped` del despliegue, las consultas en Kind y las capturas de Grafana se recopilan en Actions tras publicar las ramas. La [guía EV3](EV3.md) describe la activación de Kubernetes en nube y SonarQube, sus comprobaciones y la evidencia que debe quedar en GitHub.
