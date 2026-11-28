# EV3 · Observabilidad y cumplimiento

El alcance es `historial-clinico-svc`, el microservicio Spring Boot del caso MediCare. La base es `develop` de EV2, commit `2a991cf`. Para el entorno académico se usan datos sintéticos y H2 en memoria.

## Flujo

```mermaid
flowchart TD
    A[Commit o pull request] --> EV2[EV2 · Maven, Snyk, imagen y Compose]
    A --> B[EV3 · Auditoría de credenciales]
    B --> C[Maven Verify y cobertura JaCoCo]
    C --> D[Imagen Docker del commit]
    D --> E[Trivy y auditoría de CVE críticas]
    D --> F[Kind · verificaciones del despliegue y telemetría]
    B --> G[Snyk y Quality Gate de SonarQube para promoción]
    E --> H[Entorno ev3-produccion]
    F --> H
    G --> H
    H --> I[GHCR por digest]
    I --> J[kubectl · aplicación y observabilidad]
    J --> K[Prometheus, Loki y Grafana]
```

En **Actions → EV3 Observabilidad y cumplimiento**, el job de integración crea y elimina un clúster Kind efímero. La promoción usa el entorno `ev3-produccion` y los manifiestos que pasó el job Kind. En nube, GitHub Actions publica el artefacto analizado en GHCR y despliega el digest de esa imagen. La revisión y el identificador de ejecución quedan en anotaciones del Deployment. Los artefactos registran el commit, la referencia de imagen, el ID que ejecutó Kubernetes y el resultado de las consultas.

## Señales del dashboard

En el clúster de nube, abre Grafana con un túnel local.

```bash
kubectl -n ep3 port-forward svc/grafana 3000:3000
# En otra terminal, consulta la contraseña localmente.
kubectl -n ep3 get secret grafana-admin -o jsonpath='{.data.password}' | base64 --decode
```

Entra a `http://localhost:3000/d/ev3-historial` con el usuario `admin`. El JSON versionado está en [monitoring/ev3.json](../monitoring/ev3.json).

| Panel | Origen y unidad | Verificación |
|---|---|---|
| Disponibilidad | Scrape HTTP de Prometheus, 1 si responde | Consultar `up{job="historial-clinico"}` comparándolo con el estado Ready. |
| Solicitudes | Micrometer, solicitudes de la API por segundo | Repetir GET a `/api/expedientes` y observar su contador. |
| Errores | Micrometer, respuestas 5xx por segundo | Consultar por código HTTP y correlacionar con el panel de logs. Cero representa ausencia de errores 5xx observados en el intervalo con una serie del servicio disponible. |
| CPU y memoria | cAdvisor del kubelet, núcleos y bytes del contenedor | Observar las series del pod lanzado por el Deployment. |
| Cobertura | JaCoCo XML, porcentaje de líneas | Comparar el panel con el artefacto de pruebas del mismo run. |
| Duración de despliegue | Reloj del script, segundos desde el inicio de configuración hasta que responden los componentes | Comparar el dato con `deployment.txt`. |
| Logs | Stdout de Spring Boot, recolectado por Alloy y consultado en Loki | Buscar `http_request route=/api/expedientes`. El filtro registra la plantilla de ruta y código de respuesta. |

Pushgateway recibe las dos métricas del último despliegue del entorno y Prometheus las incorpora al dashboard. El espacio `ep3` y los servicios son internos al clúster. Los componentes de observabilidad usan almacenamiento efímero. Los artefactos de Actions permiten conservar evidencia aunque termine el entorno de prueba.

## Políticas y auditoría

| Política | Control | Evidencia |
|---|---|---|
| Cobertura de líneas de EV2 | `mvn verify` exige 100% con JaCoCo | Reportes JaCoCo y Surefire. |
| Credenciales versionadas | `audit/policy.py` busca firmas de claves y tokens rastreados y muestra solamente archivo y tipo | Salida del job **EV3 Auditoría de secretos**. |
| CVE críticas | Trivy analiza la imagen exportada y el script bloquea si el informe registra una CVE crítica | `trivy.json` y resultado del check **EV3 CVE críticas**. |
| Calidad y seguridad antes de promoción | Snyk Code, Snyk Open Source y Quality Gate de SonarQube con espera activa | Resultado del job de promoción y análisis SonarQube. |
| Fusión a main | PR, una aprobación, verificaciones requeridas y protección para administradores | Configuración del repositorio y revisión del PR. |
| Acceso al entorno | Revisor del entorno de Actions; alcance de ramas main/develop | Aprobación y registro del deployment. |

## Activación en nube

1. Selecciona un clúster de laboratorio dedicado en EKS, GKE, AKS u OKE con API accesible para el runner. El usuario de CI necesita permisos para crear el namespace, aplicar manifiestos, configurar RBAC y hacer port-forward. El rol `ep3-prometheus` consulta los kubelets a través de `nodes/proxy`, por lo que el clúster debe estar dedicado a esta simulación. El proveedor elegido debe exponer cAdvisor por esa ruta.
2. En **Settings → Environments**, crea `ev3-produccion`, limita las ramas a `main` y `develop`, habilita un revisor de la pareja y desactiva la autoaprobación. Guarda `EV3_KUBECONFIG_B64` como secreto del entorno. Codifica en base64 un kubeconfig autónomo que use credenciales y CA del clúster. Conserva el valor solo en GitHub.
3. Configura `SONAR_HOST_URL` y `SONAR_PROJECT_KEY` como variables de Actions y `SONAR_TOKEN` y `SNYK_TOKEN` como secretos. Para SonarQube Cloud agrega `SONAR_ORGANIZATION`. Verifica que el servidor recibe los informes JaCoCo de Maven y que el proyecto tiene asignado un Quality Gate con criterios de calidad y seguridad. La promoción falla si faltan los parámetros, un escaneo falla o el gate no aprueba.
4. Para GHCR, concede acceso de escritura de Actions al paquete. Haz público el paquete de la imagen de laboratorio para que los nodos puedan descargarla por digest. La primera publicación puede requerir un intento inicial, cambiar la visibilidad del paquete y reintentar.
5. En **Settings → Branches**, protege `main` con PR obligatorio, una aprobación, sin bypass administrativo y con los checks `EV3 Auditoría de secretos`, `EV3 Calidad y artefacto`, `EV3 CVE críticas` y `EV3 Kubernetes y telemetría`. Selecciona los checks de la ejecución de un PR después de que aparezcan. Puedes importar el [ruleset de main](../audit/github-ruleset.json) en **Settings → Rules → Rulesets** tras verificar que el PR ya ejecuta los checks. Aplica los mismos controles a `develop` si se usa para promocionar a nube.
6. Desde la versión incorporada a `main`, abre **Actions → EV3 Observabilidad y cumplimiento → Run workflow**, elige `main` o `develop` y marca `deploy_cloud`. Aprueba el entorno. Para promoción automática en cada push a `main` configura `EV3_CLOUD_ENABLED=true`.
7. Descarga `ev3-evidencia-nube` y guarda en el repo el enlace del run y capturas de Grafana con datos reales. Registra también el proveedor y la región sin exponer credenciales.

Referencias oficiales: [GitHub · protección de ramas](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches), [GitHub · entornos](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments), [SonarQube · Quality Gate en Actions](https://docs.sonarsource.com/sonarqube-community-build/devops-platform-integration/github-integration/adding-analysis-to-github-actions-workflow), [Grafana · recolección de logs](https://grafana.com/docs/alloy/latest/collect/logs-in-kubernetes/).

## Demostración del bloqueo

Desde la rama EV3, crea una rama `demo/ev3-secreto` y agrega a un archivo de prueba la cadena artificial `EP3_DEMO_` concatenada con `SECRET_000000000000`. Haz commit y push. En la ejecución de esa rama verifica **Auditoría de secretos = Failure** y **Kubernetes y telemetría / Despliegue Kubernetes nube = Skipped**. Conserva el enlace al run y la captura. Mantén esa rama fuera de la entrega.

## Evidencia, trabajo de la pareja y entrega

- Vincular ejecución verde, ejecución de bloqueo y evidencia del proveedor de nube. Adjuntar capturas fechadas de Grafana, del gate SonarQube, de la aprobación y de la protección de rama.
- Completar con autoría de los integrantes: por cada señal, indicar qué observaron, qué decisión tomaron y qué acción validaron. Añadir su justificación de herramientas, sus conclusiones y una reflexión individual por integrante.
- Declaración de apoyo utilizado: OpenAI Codex asistió en la implementación del código, configuración y documentación operativa de la EV3. Los integrantes deben revisar el material y completar la declaración según la [guía de Duoc UC](https://bibliotecas.duoc.cl/ia).
- Tras verificar evidencias y completar los apartados de los integrantes, crear la etiqueta `ep3-entrega` en el commit final. Verificar el acceso al enlace en incógnito y entregar ese enlace por AVA y correo docente.

Consulta los [resultados de la verificación local](evidencia-local.md).

## Evidencia de GitHub Actions

- [Primera ejecución de EV3](https://github.com/palma06/historial_clinico-svc./actions/runs/46115863373), commit `67ae6a7`. Pruebas, construcción de la imagen y despliegue en Kind aprobados. El artefacto `ev3-evidencia-kind` registró 53 s, cobertura de líneas de 100 %, disponibilidad, tráfico, errores 5xx, CPU, memoria y logs consultados en el clúster.
- [Demostración con credencial ficticia](https://github.com/palma06/historial_clinico-svc./actions/runs/46115863204), commit `454cf68`. La auditoría identificó `credencial-demo.txt` y terminó con código 1. GitHub marcó los dos despliegues como `Skipped`.
- [Informe inicial de Trivy](https://github.com/palma06/historial_clinico-svc./actions/runs/46115863373/job/140889908119). El control bloqueó siete CVE críticas de Spring MVC y Tomcat en la imagen. La actualización de dependencias conserva este control y requiere un escaneo nuevo de la imagen.

## Evidencia complementaria de Kubernetes remoto

El 28 de noviembre de 2026 se ejecutó el script `k8s/deploy.sh` manualmente en Killercoda (Kubernetes v1.37.1, dos nodos), desde el commit `874b605` de `develop`. El microservicio corrió en `controlplane` y la pila de observabilidad en `node01`. El registro conserva el resultado de los seis rollouts y la referencia de la imagen cargada. [Salida del laboratorio](evidencias/killercoda.txt)

La ejecución automatizada de referencia es el [workflow EV3 del PR #7](https://github.com/palma06/historial_clinico-svc./actions/runs/46117510356), con Kind y el artefacto `ev3-evidencia-kind`. La cobertura de 100 % informada en el laboratorio se obtuvo de las pruebas de esa revisión de código en Actions.
