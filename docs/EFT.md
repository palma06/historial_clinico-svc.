# EFT de Ingeniería DevOps | Historial clínico

## Alcance y resultados

Trabajo individual. La verificación local con Java 21 y Mockito como agente registró 20 pruebas aprobadas (8 de servicio, 9 de controlador, 1 de OpenAPI y 2 de Cucumber), sin omisiones. JaCoCo reportó 100% de las líneas incluidas en la configuración del proyecto. Para compilar localmente se usaron source y target 21 por falta de ct.sym. El POM versionado conserva release 21. Estos resultados corresponden al entorno local.

El PR a develop permite probar Docker, Kind, Istio y Prometheus sin cuentas de terceros. EP2 ejecuta Trivy y añade Snyk si existe un token. La promoción a producción sigue bloqueada sin las credenciales. Snyk pasó en el PR #9. Quedan pendientes SonarQube, Docker Hub, la publicación automática en AWS y las aprobaciones. El trabajo individual impide aprobar el propio PR.

Se utilizó asistencia de IA para revisar los flujos, preparar cambios y verificar resultados.

## AWS Academy · CloudWatch

Se importaron manualmente desde CloudShell cuatro muestras de Prometheus del artefacto `ev3-evidencia-kind` de la [ejecución 48891681489](https://github.com/palma06/historial_clinico-svc./actions/runs/48891681489). Se conservaron los tiempos del 11 de diciembre de 2026 a las 22:48 UTC. El [panel DevOps-Historial-Clinico-EFT](../monitoring/cloudwatch-lab.json) consulta `EFT/HistorialClinico` en us-east-1 sin dimensiones. Seleccionar de 22:45 a 22:55 UTC de esa fecha al revisar fuera de la ventana móvil de 24 horas.

| Indicador | Muestra en Kind | Observación en CloudWatch |
|---|---:|---|
| CoveragePercent | 100 % | 100 % de líneas incluidas |
| DeploySeconds | 72 s | 1,2 min |
| Available | 1 | Servicio activo en el instante medido |
| MeshRequests | 1 | 1 solicitud registrada por Istio |

![Panel de AWS CloudWatch con cobertura del 100 %, despliegue de 1,2 minutos, servicio activo y una solicitud de Istio](evidencias/cloudwatch-eft.png)

Los cuatro valores del panel coinciden con las muestras importadas. La disponibilidad corresponde al momento de la medición.

Consulta de solo lectura para contrastar el contador de Istio con el valor de `istio_requests.json`:

```bash
aws cloudwatch get-metric-statistics --region us-east-1 --namespace EFT/HistorialClinico --metric-name MeshRequests --start-time 2026-12-11T22:45:00Z --end-time 2026-12-11T22:55:00Z --period 300 --statistics Maximum --no-cli-pager
```

La importación ilustra una ejecución puntual. El flujo automático de producción usa la dimensión `Environment=ep3`, que identifica series distintas.

## Recorrido para revisión

1. Git. El README describe las ramas. Revisar PR #1 y #2 (funcionalidades), #4 (hotfix), #3 y #5 (integración), #6 (EP2), #7 y #8 (EV3). La rama feature/eft parte de develop e integra main para conservar los cambios de ambas ramas.
2. Automatización. El flujo de cierre es [.github/workflows/ev3.yml](../.github/workflows/ev3.yml). EP2 conserva la simulación de Compose. Un push a develop o PR a develop/main ejecuta auditoría, Maven verify en Docker con Java 21, cobertura, construcción, Trivy y pruebas en Kind. Revisar ev3-pruebas, en especial cucumber/cucumber.html, y ev3-evidencia-kind. Si Cucumber falla o falta el HTML se detiene la construcción.
3. Seguridad. Dependabot propone actualizaciones. audit/policy.py busca firmas de secretos en archivos versionados y bloquea CVE críticas del informe Trivy. En PR a main y push a main se exigen Snyk y el Quality Gate de SonarQube. El clúster efímero de integración permite probar la imagen antes de promoverla. Solo main publica la imagen validada en Docker Hub y entrega su digest al despliegue.
4. Operación. Kind instala el perfil minimal de Istio con istioctl verificado por SHA-256. En nube se requiere Istio previamente instalado con inyección por etiqueta de pod, sin deshabilitarla en ep3. La regla limita conexiones de clientes de la malla. La API mantiene una réplica por usar H2 en memoria. Prometheus consulta Envoy en 15090. El script comprueba el proxy, solicitudes recibidas, respuesta de la API, logs y métricas. Tras desplegar en nube, CloudWatch recibe cuatro muestras por ejecución bajo EFT/HistorialClinico, dimensión Environment=ep3. Son instantáneas del despliegue. El monitoreo continuo local corresponde a Prometheus, Grafana y Loki.

## Configuración externa pendiente de comprobar

- En Settings → Secrets and variables → Actions, configurar secretos SONAR_TOKEN, SNYK_TOKEN, DOCKERHUB_TOKEN con permiso de publicación. Variables SONAR_HOST_URL, SONAR_PROJECT_KEY, SONAR_ORGANIZATION si corresponde y DOCKERHUB_USERNAME. Se requiere análisis de PR habilitado en Sonar y acceso del clúster a la imagen historial-clinico-svc. Usar datos ficticios. No incluir tokens en Git.
- En Settings → Rules → Rulesets revisar o importar audit/github-ruleset.json para main. Verificar una aprobación obligatoria y los controles requeridos, incluido EV3 SonarQube. Configurar ev3-produccion con revisor y solo main. El JSON por sí solo no activa políticas.
- Para nube, configurar en ese entorno EV3_KUBECONFIG_B64 como secreto y AWS_REGION y AWS_ROLE_ARN como variables. Restringir la confianza OIDC al repositorio y entorno ev3-produccion con audiencia sts.amazonaws.com. Autorizar cloudwatch:PutMetricData solo para EFT/HistorialClinico. El clúster debe admitir los recursos de monitoring/rbac.yaml y tener Istio con las API v1 de Telemetry y DestinationRule. Usar un entorno de laboratorio autorizado. AWS puede generar cargos.
- Abrir PR feature/eft → develop y conservar el historial con merge commit. Después abrir develop → main. Revisar el resultado de Actions y solicitar revisión a otra persona autorizada antes de integrar. Con las credenciales y controles aprobados, un push a main publica en Docker Hub. La nube exige EV3_CLOUD_ENABLED=true como variable de repositorio o ejecución manual desde main con deploy_cloud activado y aprobación del entorno.
- Comprobar la etiqueta SHA en Docker Hub, el digest ejecutado en evidence/deployment.txt, el informe istio_requests.json y las métricas Available, CoveragePercent, DeploySeconds y MeshRequests en CloudWatch. Si falla AWS después del despliegue, comprobar el estado real del clúster antes de repetir. Registrar enlaces reales a las ejecuciones y evidencias sin credenciales. La documentación de EV3 describe la versión anterior.
