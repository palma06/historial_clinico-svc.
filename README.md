# Historial Clínico — Microservicio de riesgo historial-clinico

**[Evaluación final — flujo, requisitos y verificación](docs/EFT.md)**

Microservicio correspondiente al **caso caso07 — MediCare** (Telemedicina) de la Evaluación Parcial N°1.

| | |
|---|---|
| Stack | Spring Boot 4.0 · Java 21 · Maven · Spring Data JPA · H2 · springdoc-openapi |
| Calidad | JaCoCo cobertura LINE 100% · Cucumber (BDD) alineado a endpoints REST |
| Entrega | Docker / Docker Compose |

## Modelo de ramificación
Modelo elegido: GitFlow
Para este proyecto elegimos utilizar el modelo de ramificacion GitFlow, ya que permite separar el codigo estable del codigo que se encuentra en desarrollo.

Utilizaremos la rama main para mantener el código estable del proyecto y la rama develop como rama de integración, donde se incorporarán las funcionalidades desarrolladas por los integrantes del equipo.

Las nuevas funcionalidades serán desarrolladas mediante ramas feature/<nombre> y posteriormente integradas a develop mediante Pull Requests. En caso de detectar un error critico en la version estable, utilizaremos ramas hotfix/<nombre> para realizar la corrección y posteriormente integrarla a main.

## Responsabilidad (SRP)

administra los datos y la lógica del dominio de Historial Clínico del caso caso07 (MediCare). Su base de datos es una **H2 en memoria** (un solo microservicio por base), cumpliendo aislamiento de datos por dominio.

## Página de presentación

Al ejecutar el servicio, `http://localhost:8080/` muestra la página de presentación del microservicio con documentación y enlaces a:

- **Swagger UI**: `/swagger-ui/index.html`
- **OpenAPI (yaml)**: `/v3/api-docs.yaml`
- **ReDoc**: `/redoc.html`
- **H2 Console**: `/h2-console`

## Endpoints

| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/api/expedientes` | Lista todos los recursos |
| GET | `/api/expedientes/{id}` | Obtiene un recurso por id |
| POST | `/api/expedientes` | Crea un recurso |
| PUT | `/api/expedientes/{id}` | Actualiza un recurso |
| DELETE | `/api/expedientes/{id}` | Elimina un recurso |

## Documentación del proyecto

La documentación completa está en la carpeta [`docs/`](docs/):

- [`docs/00_Resumen.md`](docs/00_Resumen.md) — propósito, responsabilidad y tecnologías
- [`docs/01_Arquitectura.md`](docs/01_Arquitectura.md) — componentes, arquitectura y patrones
- [`docs/02_API.md`](docs/02_API.md) — contrato REST y ejemplos curl
- [`docs/03_Pruebas.md`](docs/03_Pruebas.md) — tests unitarios, cobertura y Cucumber
- [`docs/04_Despliegue.md`](docs/04_Despliegue.md)
- [`docs/05_Justificacion.md`](docs/05_Justificacion.md) — justificación del servicio: RF/RNF/seguridad cubiertos, stack y por qué cada tecnología AWS
- [`docs/diagramas/`](docs/diagramas/) — C4 (contexto, contenedores, componentes), secuencia e infraestructura AWS — Docker, Docker Compose e integración

## Cómo ejecutar locmente

```bash
mvn spring-boot:run
```

## Cómo ejecutar con Docker

```bash
docker compose up --build
# http://localhost:8080
```

## Cómo ejecutar las pruebas

```bash
mvn test      # unit tests + Cucumber
mvn verify    # + verificación de cobertura JaCoCo (100% LINE, falla si baja)
```
## Convenciones y Buenas Prácticas de Desarrollo (IE5)

Guía de estándares adoptada para el ciclo de vida del microservicio `historial-clinico-svc` bajo la metodología GitFlow.

### 1. Convención de Commits (Conventional Commits)

Los mensajes se estructuran bajo el formato: `tipo(alcance): descripcion-corta` (en minúsculas, modo imperativo y sin tildes).

| Tipo | Propósito | Ejemplo |
|---|---|---|
| `feat` | Nueva funcionalidad en el sistema | `feat(ui): agregar pie de pagina con version` |
| `fix` | Corrección de un defecto o bug | `fix(ui): corregir titulo de la pagina principal` |
| `docs` | Cambios exclusivos en documentación | `docs: agregar changelog del microservicio historial-clinico` |
| `chore` | Configuración, dependencias o tareas de CI/CD | `chore(ci): agregar pipeline de compilacion` |
| `test` | Incorporación o ajuste de pruebas unitarias/BDD | `test(api): agregar escenario cucumber para expedientes` |

### 2. Naming de Ramas

Las ramas temporales deben nombrarse en minúsculas y con palabras separadas por guiones medios:

- **Features:** `feature/<descripcion-corta>` (ejemplo: `feature/pagina-presentacion`, `feature/changelog`). Origen: `develop`.
- **Hotfixes:** `hotfix/<descripcion-corta>` (ejemplo: `hotfix/titulo-pagina`). Origen: `main`.

### 3. Flujo de Merge y Políticas de Integración

- **Prohibido push directo:** No se permite realizar commits o pushes directos a las ramas `main` ni `develop`. Toda integración debe canalizarse exclusivamente a través de un **Pull Request (PR)**.
- **Aprobación mínima:** Cada PR requiere obligatoriamente al menos **1 aprobación** del compañero de equipo antes de habilitar la fusión.
- **Estrategia de fusión:** Se utiliza *Merge commit* o *Squash and merge* según la granularidad del cambio.
- **Limpieza:** La rama de trabajo debe eliminarse inmediatamente tras completarse la fusión (`Delete branch`).

### 4. Estrategia de Revisión de Código (Code Review)

1. **Apertura:** El autor del PR asigna al compañero como revisor formal en GitHub.
2. **Revisión activa:** El revisor inspecciona la pestaña *Files changed*, comenta observaciones si corresponde y solo ejecuta la aprobación (*Approve*) si el cambio cumple los estándares de calidad.
3. **Validación previa:** Antes de solicitar revisión o fusionar, el autor debe garantizar en local la ejecución exitosa de pruebas y cobertura:
```bash
   mvn test
   mvn verify
```

## EP2 · Integración y entrega continua

```mermaid
flowchart LR
  PR["PR o push a develop/main"] --> T["JUnit, Cucumber y JaCoCo"]
  PR --> S["Snyk Code y dependencias"]
  T --> I["Construcción Docker"]
  I --> P["Promoción desde main"]
  I --> D["Compose temporal en PR"]
  P --> D
  S --> P
  D --> H["Healthcheck y GET /api/expedientes"]
```

- **IE1 · Imagen.** El Dockerfile separa la compilación Maven del runtime Java 21. El contenedor ejecuta el JAR con UID/GID 10001. El pipeline registra el identificador y tamaño de la imagen.
- **IE2 · Calidad.** `mvn -B verify` ejecuta las pruebas existentes y aplica la política JaCoCo de 100 % de cobertura de líneas configurada en el POM. Actions conserva los informes Surefire y JaCoCo.
- **IE3 · Seguridad.** Dependabot revisa actualizaciones de Maven y Actions semanalmente. Habilitar también Dependabot alerts en *Settings → Advanced Security*. Snyk Code y Snyk Open Source bloquean el despliegue si detectan hallazgos de severidad alta o crítica, si el análisis falla o si falta su credencial.
- **IE4 · Despliegue.** En un PR, Compose ejecuta una simulación temporal después de las pruebas y la construcción de la imagen. El resultado de Snyk se conserva como comprobación independiente. En `main`, el despliegue requiere además que Snyk apruebe la promoción. En ambos casos, otro job carga la imagen construida para el mismo SHA, verifica su etiqueta OCI y la arranca con Compose sin recompilar. El artefacto de despliegue incluye SHA, ID de la imagen, ejecución, registros y respuesta HTTP. El entorno simulado se apaga al finalizar.
- **IE5 · Orquestación.** Compose publica solo en localhost y aplica reinicio, healthcheck HTTP, límite de 1 CPU y 512 MiB, descarte de capacidades y bloqueo de elevación de privilegios. El entorno simulado deshabilita la consola H2. La configuración mantiene una instancia. Cada réplica tendría datos H2 independientes. Para escalar con datos compartidos, el equipo debe definir una base externa y una estrategia de acceso.

### Configuración de GitHub

1. Activar Snyk Code en la organización Snyk y agregar `SNYK_TOKEN` en *Settings → Secrets and variables → Actions*. Si se validan PR de Dependabot, agregar el mismo nombre en los secretos de Dependabot. Los PR externos sin acceso al secreto necesitan validación desde una rama interna revisada.
2. Integrar por PR conforme a GitFlow y exigir las comprobaciones de pruebas, seguridad e imagen al fusionar. El workflow declara solo permisos de lectura.
3. Tras integrar a `main`, abrir *Actions → EP2 CI/CD* y revisar el resultado de los jobs y los artefactos de evidencia.

### Declaración de uso de IA

Se utilizó OpenAI Codex para apoyo de consultas.

### Reflexión Individual

El desarrollo de esta evaluación me permitió comprender la importancia de la observabilidad, el monitoreo y la seguridad dentro de un entorno DevOps. A través de la extensión del pipeline trabajado en la evaluación anterior, pude profundizar en el uso de métricas, registros de eventos y mecanismos de validación del cumplimiento normativo.

Uno de los principales aprendizajes fue entender que un pipeline no solo debe automatizar la construcción y el despliegue de una aplicación, sino también facilitar la detección de errores, evaluar el rendimiento del sistema y contribuir a su correcto funcionamiento.

Finalmente, esta experiencia me permitió fortalecer mis competencias técnicas, mi capacidad para resolver problemas y mi comprensión del ciclo de vida del software, reconociendo la importancia de implementar buenas prácticas DevOps para desarrollar soluciones más confiables, seguras y mantenibles.

### Ver evidencia del despliegue simulado

https://github.com/palma06/historial_clinico-svc./actions/runs/42339042159/job/128302736990


## EV3 · Observabilidad y cumplimiento

Consulta la [guía de operación, verificación y entrega de EV3](docs/EV3.md).

### Evidencias EV3

| Evidencia | Resultado comprobado |
|---|---|
| [CI/CD de EV2 en el PR #7](https://github.com/palma06/historial_clinico-svc./actions/runs/46117510275) | Pruebas, construcción de imagen, Snyk y simulación con Docker Compose aprobados. |
| [EV3 en GitHub Actions](https://github.com/palma06/historial_clinico-svc./actions/runs/46117510356) | Auditoría, Trivy y despliegue automático en Kind aprobados. El artefacto `ev3-evidencia-kind` contiene las consultas de telemetría. |
| [Despliegue en Killercoda](docs/evidencias/killercoda.txt) | El script versionado se ejecutó manualmente en un clúster remoto de dos nodos. Los seis pods quedaron listos y el despliegue registró 112 s. |
| [Ejecución de bloqueo](https://github.com/palma06/historial_clinico-svc./actions/runs/46115863204) | La auditoría rechazó la credencial ficticia y GitHub Actions omitió los dos despliegues. |

El trabajo quedó integrado en `develop` a través del [PR #7](https://github.com/palma06/historial_clinico-svc./pull/7). La verificación de SonarQube y el despliegue automatizado en un servicio de Kubernetes administrado siguen pendientes.
### Declaración IA

Herramienta: Gemini (Google)
Ámbitos y casos de uso asistido:
- **Soporte de comandos en terminal:** asistencia en resolución de incidencias locales de git.
- **Formato de documentación:** estructuración visual de tablas comparativas.

### Trazabilidad del código y flujo git (IE2/IE5):

| Hito | Rama destino | Mensaje Commit | Hito |
|---|---|---|---|
| `feature 1` | develop | feat(ui): agregar pie de pagina con version del servicio | `PR revisado y fusionado a develop` |
| `feature 2` | develop | docs: agregar changelog del microservicio historial-clinico  | `PR revisado y fusionado a develop` |
| `hotfix` | main | fix(ui): corregir título de la página principal | `PR revisado y fusionaod a main` |
| `sync hotfix` | develop | merge branch ´main´ into develop | `merge en local para propagar parche a integracion` |
| `cierre ep01` | main | release: integrar cambios de develop a main | `PR final con github actions en verde` |
