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

## Verificación de la actualización de dependencias

- Spring Boot 4.0.10 incorpora Spring Framework 7.0.11 y Tomcat 11.0.27. Se actualizaron springdoc y las dependencias de pruebas para conservar la API, OpenAPI, la consola H2 de desarrollo y los escenarios de la EV2.
- `mvn -B clean verify` aprobó las 20 pruebas y el gate de cobertura de líneas. La prueba local del JAR verificó la API, OpenAPI, H2, el endpoint de disponibilidad y el contador HTTP de Prometheus.
- Trivy 0.70.0 analizó el JAR actualizado y la política local aprobó sin CVE críticas. La verificación de la imagen completa se repite en GitHub Actions con la actualización publicada.

## Corrección detectada en el PR #7

[Snyk en el PR #7](https://github.com/palma06/historial_clinico-svc./actions/runs/46117098942/job/140893254032) reportó un hallazgo alto en `jaxb-core`. Las entidades del servicio se mapean exclusivamente con anotaciones JPA. Se desactivó el mapeo XML de Hibernate y se retiró `jaxb-runtime` del starter JPA, lo cual retira también `jaxb-core` del JAR.

Se verificaron localmente las 20 pruebas, el 100 % de cobertura de líneas, la ausencia de ambos binarios en el JAR, los endpoints de la API, OpenAPI, la consola H2 de desarrollo, el estado Ready y el contador HTTP de Prometheus. El chequeo Snyk se vuelve a ejecutar en el PR con el commit de corrección.
