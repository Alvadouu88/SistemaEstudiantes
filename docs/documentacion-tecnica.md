# Documentación técnica — Khipu

**Sistema de gestión y seguimiento académico (SistemaEstudiantes)**
Versión 0.0.1-SNAPSHOT · Noviembre 2026

---

## Contenido

1. [Introducción](#1-introducción)
2. [Arquitectura](#2-arquitectura)
3. [Tecnologías](#3-tecnologías)
4. [Estructura del proyecto](#4-estructura-del-proyecto)
5. [Instalación y configuración](#5-instalación-y-configuración)
6. [Base de datos](#6-base-de-datos)
7. [Capa de aplicación](#7-capa-de-aplicación)
8. [Lógica de negocio por módulo](#8-lógica-de-negocio-por-módulo)
9. [Seguridad](#9-seguridad)
10. [API REST](#10-api-rest)
11. [Frontend](#11-frontend)
12. [Pruebas](#12-pruebas)
13. [Convenciones de código](#13-convenciones-de-código)
14. [Mantenimiento](#14-mantenimiento)
15. [Limitaciones conocidas y trabajo futuro](#15-limitaciones-conocidas-y-trabajo-futuro)

---

## 1. Introducción

### 1.1 Propósito

Este documento describe la arquitectura, el modelo de datos, los componentes, la seguridad y la API de **Khipu**. Está dirigido a los desarrolladores que mantengan o amplíen el sistema y a los responsables de instalarlo. El uso funcional de las pantallas está en el [Manual de usuario](manual/manual-usuario.md).

### 1.2 Alcance

Khipu es una aplicación web para una institución universitaria que cubre:

- **Gestión:** estudiantes, docentes, cursos y usuarios.
- **Académico:** periodos, planes de estudio (malla curricular), secciones, esquemas de evaluación, matrículas e inscripciones.
- **Docencia:** asistencia, calificaciones, calendario semanal y solicitudes de reprogramación.
- **Reportes:** historial académico, seguimiento de riesgo académico y dashboard.

Tiene dos roles: **ADMINISTRADOR** y **DOCENTE**. Los estudiantes no tienen usuario.

### 1.3 Decisiones de diseño principales

| Decisión | Motivo |
|---|---|
| Monolito Spring Boot con vistas Thymeleaf y una API REST en el mismo proceso | Un solo despliegue. Las pantallas y la API reutilizan los mismos servicios y DTOs. |
| **Las reglas de integridad viven en PostgreSQL** (constraints, funciones y triggers) | La regla se cumple sin importar quién escriba (pantalla, API o script SQL). Java traduce el error de la BD a un mensaje para el usuario. |
| Esquema administrado por scripts SQL (`ddl-auto=none`) | El esquema real (triggers, vistas, funciones) no se puede generar desde JPA. Las entidades solo mapean lo que ya existe. |
| Reportes con `JdbcTemplate` y `record` | Las consultas de agregación de varias tablas no encajan como entidades. |
| Cálculo del riesgo académico centralizado en `SeguimientoService` | Las reglas de puntaje están en un solo lugar: Seguimiento, Dashboard, panel del docente y API lo consultan, así que un estudiante tiene el mismo nivel en todas las pantallas, y un cambio de regla se aplica en todas a la vez. |
| Código, mensajes y nombres en español | Coherencia con el dominio y con los usuarios finales. |

---

## 2. Arquitectura

### 2.1 Vista general

```mermaid
flowchart LR
    subgraph Cliente
        N[Navegador]
        C[Cliente REST / Swagger UI]
    end
    subgraph App["Aplicación Spring Boot (Java 17)"]
        direction TB
        S1["SecurityFilterChain<br/>formulario + sesión (@Order 2)"]
        S2["SecurityFilterChain<br/>HTTP Basic sin estado (@Order 1)"]
        MVC["controller/<br/>@Controller → Thymeleaf"]
        API["controller/api/<br/>@RestController → JSON"]
        SRV["service/<br/>lógica de negocio, @Transactional"]
        REP["repository/<br/>JpaRepository + JdbcTemplate"]
    end
    DB[("PostgreSQL<br/>GestorEstudiantes<br/>tablas · vistas · funciones · triggers")]
    N -->|HTML / POST con CSRF| S1 --> MVC
    C -->|JSON + Basic| S2 --> API
    MVC --> SRV
    API --> SRV
    SRV --> REP --> DB
```

### 2.2 Capas

| Capa | Paquete | Responsabilidad |
|---|---|---|
| Presentación web | `controller` + `templates/` | Recibe formularios, valida con Bean Validation, llama al servicio y devuelve la vista. Mensajes *flash* `exito`/`error`. |
| API REST | `controller.api` | Mismos casos de uso en JSON. Errores uniformes con `ApiExceptionHandler`. |
| Negocio | `service` | Reglas de aplicación, transacciones, conversión entidad → DTO, traducción de errores de la BD. |
| Datos | `repository`, `model` | Entidades JPA, repositorios derivados, consultas nativas a funciones SQL y reportes con `JdbcTemplate`. |
| Reglas de integridad | `base de datos/basededatosuniversidad.sql` | Constraints, funciones `fn_…` y triggers `trg_…` con mensajes en español. |

### 2.3 Flujo de una operación con regla en la BD

```mermaid
sequenceDiagram
    actor U as Usuario
    participant C as MatriculaController
    participant S as MatriculaService
    participant R as DetalleMatriculaRepository
    participant DB as PostgreSQL
    U->>C: POST /matriculas/{id}/inscribir
    C->>S: inscribir(idMatricula, idSeccion)
    S->>R: saveAndFlush(detalle)
    R->>DB: INSERT detalle_matricula
    DB->>DB: trg_validar_inscripcion → fn_validar_inscripcion
    DB-->>R: ERROR: Cruce de horario con ISI101-A (…)
    R-->>S: DataAccessException
    S-->>C: MensajeErrorBd.comoExcepcion(e) → IllegalArgumentException
    C-->>U: redirect + flash "error" con el mensaje de la BD
```

El `saveAndFlush` va **dentro del `try`** para que el trigger se ejecute ahí y no al confirmar la transacción.

---

## 3. Tecnologías

| Componente | Versión | Uso |
|---|---|---|
| Java | 17 | Lenguaje. |
| Spring Boot | 4.1.1 | `starter-webmvc`, `starter-data-jpa`, `starter-security`, `starter-validation`, `starter-thymeleaf`, `devtools`. |
| Hibernate / JPA | (gestionado por Spring Boot) | ORM, dialecto `PostgreSQLDialect`. |
| PostgreSQL | 14 o superior recomendado | Base de datos `GestorEstudiantes`. |
| Thymeleaf + `thymeleaf-extras-springsecurity6` | (gestionado) | Vistas del servidor y etiquetas `sec:`. |
| springdoc-openapi (`webmvc-ui`) | 3.2.0 | Swagger UI para la API REST. |
| Lombok | (gestionado) | `@Getter`, `@Setter`, `@Builder`, `@RequiredArgsConstructor`. |
| Bootstrap | 5.3.3 (CDN jsdelivr) | Maquetación y componentes. |
| Bootstrap Icons | CDN | Íconos del menú lateral y de las acciones. |
| JUnit 5 + Mockito | (gestionado) | Pruebas unitarias. |
| Maven Wrapper | `mvnw` / `mvnw.cmd` | Compilación y ejecución. |

---

## 4. Estructura del proyecto

```
SistemaEstudiantes/
├── base de datos/
│   ├── basededatosuniversidad.sql   Esquema completo (sin datos)
│   ├── datos_completos.sql          Datos de prueba
│   └── LEEME.md                     Cómo crear la BD
├── docs/
│   ├── manual/                      Manual de usuario + capturas
│   └── documentacion-tecnica.md     Este documento
├── src/main/java/com/marcos/sistemaestudiantes/
│   ├── SistemaEstudiantesApplication.java
│   ├── config/        SecurityConfig, InitialDataConfig, OpenApiConfig
│   ├── controller/    20 controladores MVC + ModeloComunAdvice
│   │   └── api/       10 controladores REST + ApiExceptionHandler
│   ├── dto/           49 records (Request / Response / Reporte)
│   ├── model/         27 entidades (3 vistas @Immutable)
│   ├── repository/    29 repositorios (2 con JdbcTemplate)
│   └── service/       19 servicios + MensajeErrorBd
├── src/main/resources/
│   ├── application.properties
│   ├── templates/<módulo>/<módulo>.html, fragments/sidebar.html, error.html
│   └── static/css, static/js, static/images
├── src/test/java/…/service/SeguimientoServiceTest.java
├── .env               Credenciales (no se sube a git)
└── pom.xml
```

---

## 5. Instalación y configuración

### 5.1 Requisitos

- JDK 17 o superior.
- PostgreSQL con los clientes `createdb`, `psql` y `pg_dump` en el `PATH`.
- No hace falta instalar Maven: se usa el wrapper incluido.

### 5.2 Crear la base de datos

Desde la carpeta `base de datos/`:

```powershell
createdb -E UTF8 -T template0 GestorEstudiantes
```
```powershell
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f basededatosuniversidad.sql
```
```powershell
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f datos_completos.sql
```

`datos_completos.sql` se niega a correr si la BD ya tiene datos (roles, docentes o periodos).

### 5.3 Variables de entorno (`.env`)

En la raíz del proyecto, con formato `.properties`. Se carga con `spring.config.import=optional:file:.env[.properties]`.

| Variable | Descripción | Ejemplo |
|---|---|---|
| `URL_DB` | URL JDBC | `jdbc:postgresql://localhost:5432/GestorEstudiantes` |
| `DB_USER` | Usuario de PostgreSQL | `postgres` |
| `DB_PASSWORD` | Contraseña de PostgreSQL | — |
| `BOOT_USER` | Usuario del administrador inicial | `admin` |
| `BOOT_PASSWORD` | Contraseña del administrador inicial | — |

> El archivo `.env` está en `.gitignore`. Nunca suba credenciales reales al repositorio.

### 5.4 Configuración de la aplicación (`application.properties`)

| Propiedad | Valor | Nota |
|---|---|---|
| `spring.jpa.hibernate.ddl-auto` | `none` | Hibernate no toca el esquema. |
| `spring.jpa.show-sql` / `format_sql` | `true` | Útil en desarrollo; desactivar en producción. |
| `spring.thymeleaf.cache` | `false` | Recarga de plantillas en desarrollo; activar en producción. |
| `app.bootstrap.admin.username/password` | `${BOOT_USER}` / `${BOOT_PASSWORD}` | Usadas por `InitialDataConfig`. |
| `springdoc.packages-to-scan` | `…controller.api` | Swagger solo documenta la API. |
| `springdoc.swagger-ui.path` | `/swagger-ui.html` | |

### 5.5 Ejecutar

```powershell
./mvnw spring-boot:run
```

- Aplicación: `http://localhost:8080` (redirige a `/login`).
- Swagger UI: `http://localhost:8080/swagger-ui.html`.
- Al arrancar, `InitialDataConfig` (un `CommandLineRunner`) crea el usuario administrador `BOOT_USER` si no existe, con el rol `ADMINISTRADOR`.

Para generar el JAR ejecutable:

```powershell
./mvnw clean package
```
```powershell
java -jar target/SistemaEstudiantes-0.0.1-SNAPSHOT.jar
```

### 5.6 Datos de prueba

| Usuario | Roles | Contraseña |
|---|---|---|
| `cmendoza` | ADMINISTRADOR y DOCENTE (DOC001) | `123456` |
| `mflores`, `jmendoza`, … (uno por docente) | DOCENTE | `123456` |
| `jperez` | DOCENTE (inactivo) | `123456` |

Periodos: 2025-1, 2025-2 y 2026-1 cerrados; 2026-2 en curso; 2027-1 planificado con la matrícula abierta. En 2027-1 hay casos preparados de **cupo** (ISI101-A), **cruce** (ISI102-A) y **prerrequisito** (ISI110-A).

---

## 6. Base de datos

### 6.1 Resumen

| Objeto | Cantidad |
|---|---|
| Tablas | 26 |
| Vistas | 5 |
| Funciones | 25 (18 de trigger y 7 invocables) |
| Triggers | 18 |
| Índices adicionales | 23 |

Convenciones: tablas en `snake_case` singular; PK `id_<tabla>` (`bigint` identidad); FK con el mismo nombre que la PK referida; constraints `ck_…`, `uq_…`, `fk_…`; estados como `varchar` en MAYÚSCULAS con `CHECK`.

### 6.2 Modelo entidad-relación

![Modelo entidad-relación de Khipu](img/modelo-er.svg)

Cada caja muestra la clave primaria (PK), las claves foráneas (FK) y las columnas principales; el detalle completo está en el diccionario de datos (6.3). Las líneas van del lado “uno” (dos barras) al lado “muchos” (pata de gallo); el círculo indica “cero o uno” (`tarifa_periodo` por periodo y `usuario` por docente).

Las columnas de auditoría (`registrado_por`, `abierta_por`, `cerrada_por`, `cambiado_por`, `solicitado_por`, `resuelto_por`, `id_usuario`) referencian a `usuario` y no se dibujan para no saturar el diagrama.

### 6.3 Diccionario de datos

Notación: **NN** = obligatorio; **UQ** = único; los valores por defecto van entre paréntesis.

#### Organización académica

| Tabla | Columnas | Restricciones |
|---|---|---|
| `carrera` | `id_carrera`, `codigo` varchar(20) NN UQ, `nombre` varchar(150) NN, `activa` bool (true) | — |
| `plan_estudio` | `id_plan`, `id_carrera` NN, `codigo` varchar(30) NN UQ, `nombre` varchar(150) NN, `cantidad_ciclos` smallint (10), `estado` (BORRADOR) | estado ∈ BORRADOR, VIGENTE, INACTIVO; ciclos 1–20 |
| `curso` | `id_curso`, `codigo` varchar(30) NN UQ, `nombre` varchar(150) NN, `tipo` (OBLIGATORIO), `activo` bool (true) | tipo ∈ OBLIGATORIO, ELECTIVO |
| `plan_curso` | `id_plan_curso`, `id_plan` NN, `id_curso` NN, `ciclo` smallint, `creditos` numeric(4,1), `horas_semanales` numeric(4,1), `cantidad_sesiones` smallint | UQ (plan, curso); ciclo 1–20; créditos y horas > 0; sesiones ∈ {1, 2} |
| `plan_curso_prerrequisito` | `id_plan_curso`, `id_plan_curso_requisito` | PK compuesta; distintos; trigger: mismo plan y sin ciclos |
| `periodo_academico` | `id_periodo`, `codigo` varchar(20) NN UQ, `fecha_inicio`, `fecha_fin`, `inicio_matricula`, `fin_matricula` (date NN), `estado` (PLANIFICADO) | estado ∈ PLANIFICADO, EN_CURSO, CERRADO; fin ≥ inicio |
| `tarifa_periodo` | `id_tarifa`, `id_periodo` UQ, `costo_matricula`, `costo_credito_mensual` numeric(10,2), `cantidad_mensualidades` smallint | costo ≥ 0; cuotas 1–12 |

#### Personas y accesos

| Tabla | Columnas | Restricciones |
|---|---|---|
| `estudiante` | `id_estudiante`, `codigo` varchar(20) UQ, `tipo_documento`, `numero_documento`, `nombres`, `apellidos`, `fecha_nacimiento`, `correo`, `telefono`, `estado` (ACTIVO) | UQ (tipo, número); DNI de 8 dígitos; correo con formato; estado ∈ ACTIVO, INACTIVO, EGRESADO, RETIRADO; documento ∈ DNI, CE, PASAPORTE, OTRO |
| `estudiante_plan` | `id_estudiante_plan`, `id_estudiante`, `id_plan`, `fecha_ingreso` date, `estado` (ACTIVO) | UQ (estudiante, plan); estado ∈ ACTIVO, FINALIZADO, RETIRADO |
| `docente` | `id_docente`, `codigo` varchar(20) UQ, `tipo_documento`, `numero_documento`, `nombres`, `apellidos`, `correo`, `telefono`, `activo` bool | UQ (tipo, número); DNI de 8 dígitos; correo con formato |
| `usuario` | `id_usuario`, `id_docente` UQ (nullable), `nombre_usuario` varchar(50) UQ, `nombre_mostrar`, `password_hash` varchar(255), `activo`, `creado_en` timestamptz | nombre en minúsculas; hash de al menos 50 caracteres (BCrypt) |
| `rol` | `id_rol`, `codigo` varchar(30) UQ, `nombre` | Valores: ADMINISTRADOR, DOCENTE |
| `usuario_rol` | `id_usuario`, `id_rol` | PK compuesta; trigger `trg_validar_usuario_rol` |

#### Secciones y evaluaciones

| Tabla | Columnas | Restricciones |
|---|---|---|
| `seccion` | `id_seccion`, `id_plan_curso`, `id_periodo`, `id_docente`, `codigo` varchar(20), `cupo` smallint, `estado` (BORRADOR) | UQ (plan_curso, periodo, código); cupo > 0; estado ∈ BORRADOR, ABIERTA, CERRADA, CANCELADA |
| `seccion_horario` | `id_horario`, `id_seccion`, `dia_semana` 1–7, `hora_inicio`, `hora_fin` time, `aula`, `modalidad` (PRESENCIAL) | UQ (sección, día, hora inicio); fin > inicio; inmutable (trigger) |
| `seccion_docente_historial` | `id_historial`, `id_seccion`, `id_docente_anterior`, `id_docente_nuevo`, `motivo` NN, `cambiado_por`, `cambiado_en` | docentes distintos; motivo no vacío |
| `evaluacion_curso` | `id_evaluacion_curso`, `id_plan_curso`, `id_periodo`, `codigo`, `nombre`, `peso_porcentaje` numeric(5,2), `semana` 1–18, `sesion` 1–2 | UQ (plan_curso, periodo, código); 0 < peso ≤ 100 |
| `evaluacion` | `id_evaluacion`, `id_seccion`, `id_evaluacion_curso` | UQ (sección, evaluación_curso). Réplica del esquema por sección. |

#### Matrícula, notas y asistencia

| Tabla | Columnas | Restricciones |
|---|---|---|
| `matricula` | `id_matricula`, `id_estudiante_plan`, `id_periodo`, `fecha_matricula` date, `estado` (REGISTRADA), `registrado_por` | UQ (estudiante_plan, periodo); estado ∈ REGISTRADA, CONFIRMADA, ANULADA |
| `detalle_matricula` | `id_detalle`, `id_matricula`, `id_seccion`, `estado` (INSCRITO), `fecha_retiro` | UQ (matrícula, sección); `fecha_retiro` solo si RETIRADO |
| `calificacion` | `id_calificacion`, `id_detalle`, `id_evaluacion`, `nota` numeric(4,2), `registrado_por`, `registrado_en`, `motivo_cambio` | UQ (detalle, evaluación); 0 ≤ nota ≤ 20 |
| `calificacion_auditoria` | `id_auditoria`, `id_calificacion`, `nota_anterior`, `nota_nueva`, `id_usuario`, `motivo`, `fuera_de_plazo` bool, `registrado_en` | motivo obligatorio si `fuera_de_plazo` |
| `sesion_clase` | `id_sesion`, `id_seccion`, `id_horario`, `fecha`, `tema`, `estado` (ABIERTA), `abierta_por/en`, `cerrada_por/en` | UQ (sección, horario, fecha); datos de cierre coherentes con el estado |
| `asistencia` | `id_asistencia`, `id_sesion`, `id_detalle`, `asistio` bool (true) | UQ (sesión, detalle) |
| `solicitud_reprogramacion` | `id_solicitud`, `tipo`, `id_evaluacion` / `id_horario`, `fecha_original`, `fecha_nueva`, `hora_inicio_nueva`, `hora_fin_nueva`, `motivo`, `estado` (PENDIENTE), `solicitado_por/en`, `resuelto_por/en`, `comentario_resolucion` | tipo ∈ CLASE, EVALUACION (con sus columnas); estado ∈ PENDIENTE, APROBADA, RECHAZADA; resolución coherente |
| `pago` | `id_pago`, `id_matricula`, `tipo_pago`, `numero_mensualidad`, `monto`, `fecha_pago`, `medio_pago`, `referencia`, `estado` (CONFIRMADO), `registrado_por` | tipo ∈ MATRICULA, MENSUALIDAD; monto > 0. Ninguna regla académica depende de los pagos. |

### 6.4 Vistas

| Vista | Contenido | Uso en Java |
|---|---|---|
| `v_evaluacion_seccion` | Cada evaluación de sección con `fecha_programada` (calculada con `fn_fecha_evaluacion`), `fecha_reprogramada`, `fecha_efectiva` y `fecha_limite_notas` (+7 días). | `EvaluacionSeccionVista` (`@Immutable`) |
| `v_resultado_curso` | Por inscripción: evaluaciones, notas registradas, `promedio_ponderado` (sin redondear parciales), `nota_final` redondeada y `resultado` (aprueba con 14). | `ResultadoCursoVista` (`@Immutable`) |
| `v_resumen_asistencia` | Por inscripción: clases, asistencias, faltas y `porcentaje_asistencia` (solo sesiones cerradas). | Reportes con `JdbcTemplate` |
| `v_solicitud_reprogramacion` | Solicitud con sección, curso, docente, evaluación u horario original, solicitante y resolutor. | `SolicitudReprogramacionVista` (`@Immutable`) |
| `v_costo_matricula` | Créditos inscritos (incluye retirados), mensualidad y costo total del periodo según `tarifa_periodo`. | Sin pantalla (ver la [sección 15](#15-limitaciones-conocidas-y-trabajo-futuro)) |

### 6.5 Funciones invocables

| Función | Devuelve | Descripción | Llamada desde |
|---|---|---|---|
| `fn_abrir_asistencia(seccion, horario, fecha, tema, usuario)` | `bigint` | Crea la sesión y una fila de asistencia por alumno inscrito. Valida docente, sección abierta, periodo en curso, día del horario y clase no reprogramada. | `SesionClaseRepository` |
| `fn_marcar_asistencia(sesion, detalle, asistio, usuario)` | `void` | Marca presente o falta en una sesión abierta. | Disponible para scripts; la app actualiza `asistencia` con JPA |
| `fn_cerrar_asistencia(sesion, usuario)` | `TABLE(presentes, ausentes)` | Cierra la sesión (ya no se modifica). | `SesionClaseRepository` |
| `fn_clonar_esquema_evaluacion(plan_curso, origen, destino)` | `int` | Copia el esquema de un curso entre periodos. | `EvaluacionCursoRepository` |
| `fn_clonar_esquema_plan(plan, origen, destino)` | `int` | Copia los esquemas de todos los cursos de un plan. | `EvaluacionCursoRepository` |
| `fn_fecha_evaluacion(seccion, semana, sesion)` | `date` | Fecha real de una evaluación según el horario de la sección. | Vistas |
| `fn_es_administrador(usuario)` | `boolean` | Indica si el usuario tiene el rol ADMINISTRADOR. | Triggers de notas y solicitudes |

### 6.6 Triggers

| Tabla | Trigger | Momento | Regla |
|---|---|---|---|
| `plan_curso_prerrequisito` | `trg_validar_prerrequisito` | BEFORE INS/UPD | Mismo plan; sin ciclos en el grafo de prerrequisitos. |
| `evaluacion_curso` | `trg_validar_evaluacion_curso` | BEFORE INS/UPD | Solo con el periodo PLANIFICADO; suma de pesos ≤ 100 %; la sesión existe según `cantidad_sesiones`; no cambia de periodo. |
| `evaluacion_curso` | `trg_validar_eliminar_evaluacion_curso` | BEFORE DEL | Solo en periodo planificado y sin notas. |
| `evaluacion_curso` | `trg_propagar_evaluacion_curso` | AFTER INS | Crea la `evaluacion` en cada sección existente. |
| `seccion` | `trg_asignar_evaluaciones_seccion` | AFTER INS | Copia el esquema del curso a la sección nueva. |
| `seccion` | `validar_apertura_seccion` | BEFORE UPD estado | Abrir exige esquema = 100 %, sesiones y horas del horario completas. |
| `seccion` | `trg_validar_cambio_docente` | BEFORE UPD id_docente | Sección no cancelada y docente nuevo activo (el historial lo inserta `SeccionService`). |
| `seccion_horario` | `trg_proteger_horario_seccion` | BEFORE INS/UPD/DEL | Solo se insertan horarios con la sección en BORRADOR; después son inmutables. |
| `evaluacion` | `trg_validar_evaluacion_seccion` | BEFORE INS/UPD | La evaluación corresponde al curso y periodo de la sección. |
| `periodo_academico` | `trg_cerrar_periodo` | AFTER UPD estado | Al cerrar: secciones ABIERTA → CERRADA, BORRADOR → CANCELADA; un periodo cerrado no se reabre. |
| `matricula` | `trg_validar_matricula` | BEFORE INS/UPD | Periodo no cerrado; fecha dentro de la ventana de matrícula. |
| `detalle_matricula` | `trg_validar_inscripcion` | BEFORE INS/UPD | Mismo periodo; curso del plan; sección abierta; cupo; sin curso repetido; sin cruce; prerrequisitos aprobados. |
| `calificacion` | `trg_validar_plazo_calificacion` | BEFORE INS/UPD nota | Desde la fecha efectiva hasta +7 días; fuera de plazo solo un administrador con motivo. |
| `calificacion` | `trg_auditar_calificacion` | AFTER INS/UPD nota | Inserta en `calificacion_auditoria` (nota anterior, nueva, usuario, motivo, fuera de plazo). |
| `solicitud_reprogramacion` | `trg_validar_solicitud_reprogramacion` | BEFORE INS | Docente a cargo; sección abierta; fecha futura dentro del periodo; clase sin asistencia; evaluación sin notas; sin otra solicitud pendiente. |
| `solicitud_reprogramacion` | `trg_validar_resolucion_solicitud` | BEFORE UPD | Solo un administrador resuelve; una sola vez; datos inmutables; no aprueba si la fecha pasó o ya hay notas o asistencia. |
| `usuario_rol` | `trg_validar_usuario_rol` | BEFORE INS/UPD | El rol DOCENTE exige un docente vinculado. |
| `usuario` | `trg_validar_usuario_docente` | BEFORE UPD id_docente | Un usuario vinculado a un docente debe tener el rol DOCENTE. |

---

## 7. Capa de aplicación

### 7.1 Entidades (`model`)

| Entidad | Tabla | Notas |
|---|---|---|
| `Carrera`, `PlanEstudio`, `PlanCurso`, `Curso` | `carrera`, `plan_estudio`, `plan_curso`, `curso` | Prerrequisitos como `@ManyToMany` sobre `plan_curso_prerrequisito`. |
| `Estudiante`, `EstudiantePlan`, `Docente` | — | |
| `Usuario`, `Rol` | `usuario`, `rol` | Roles `@ManyToMany` vía `usuario_rol`. |
| `PeriodoAcademico`, `TarifaPeriodo` | — | |
| `Seccion`, `SeccionHorario`, `SeccionDocenteHistorial` | — | |
| `EvaluacionCurso`, `Evaluacion` | — | |
| `Matricula`, `DetalleMatricula`, `Pago` | — | |
| `Calificacion`, `CalificacionAuditoria` | — | |
| `SesionClase`, `Asistencia` | — | |
| `SolicitudReprogramacion` | — | |
| `EvaluacionSeccionVista`, `ResultadoCursoVista`, `SolicitudReprogramacionVista` | Vistas `v_…` | `@Immutable`, solo lectura. |

Reglas de mapeo: `@Column(name = …)` explícito con `nullable`/`length`; FKs `@ManyToOne(fetch = LAZY)`; ids `Long`; notas y pesos `BigDecimal`; fechas `LocalDate`/`OffsetDateTime`; estados `String`.

### 7.2 Repositorios (`repository`)

- 27 interfaces `JpaRepository` con métodos derivados (`existsByCodigoIgnoreCaseAndIdNot`, `findBySeccion_IdAndEstado`) y `@Query` JPQL o nativas cuando hace falta.
- Funciones SQL con `@Query(value = "SELECT fn_…(:p)", nativeQuery = true)` + `@Transactional`.
- **`DashboardRepository`** y **`SeguimientoRepository`**: `@Repository` con `JdbcTemplate` que devuelven `record` internos (inscripciones con notas y asistencia, notas pendientes, esquemas incompletos, desaprobados pendientes).

### 7.3 Servicios (`service`)

| Servicio | Responsabilidad |
|---|---|
| `CursoService`, `DocenteService`, `EstudianteService` | CRUD con paginación, búsqueda, normalización de códigos y unicidad. |
| `UsuarioService` | Usuarios, roles, vínculo con docente, contraseñas (BCrypt), reglas de autoprotección y último administrador. |
| `UsuarioSecurityService` | `UserDetailsService`: carga el usuario activo y sus roles `ROLE_…`. |
| `PeriodoAcademicoService` | CRUD de periodos, validación de fechas y cruces, avance PLANIFICADO → EN_CURSO → CERRADO, clonado de esquemas al crear. |
| `MallaService` | Planes, cursos de la malla, prerrequisitos y estado del plan. |
| `EvaluacionCursoService` | Esquema de evaluaciones por curso y periodo; copiar desde otro periodo. |
| `SeccionService` | Listados por periodo y curso, secciones del docente, cambio de docente con historial. |
| `MatriculaService` | Matrícula, inscripción, retiro, confirmación, anulación y eliminación; ventana de matrícula; creación de `estudiante_plan`. |
| `ClaseService` | Calendario real de una sección: horarios + reprogramaciones aprobadas (`clasesEntre`, `claseEnCurso`, `proximaClase`, `clasesReprogramables`). |
| `CalendarioDocenteService` | Semana del docente (lunes a sábado, 08:00–24:00) con clases y evaluaciones. |
| `AsistenciaService` | Reservado (vacío): la asistencia todavía la maneja `SeccionDocenteController` con `SesionClaseRepository` y `AsistenciaRepository`. |
| `EvaluacionService` | Evaluaciones de una sección con fecha efectiva y plazo. |
| `CalificacionService` | Registro de notas del docente, corrección del administrador con motivo, promedios parciales y auditoría. |
| `SolicitudReprogramacionService` | Crear solicitudes (clase: calcula la hora de fin con la duración del horario) y aprobar o rechazar. |
| `HistorialAcademicoService` | Historial por periodo: cursos, notas, asistencia y ponderado del ciclo. |
| `SeguimientoService` | Calcula el riesgo académico (puntaje, nivel y motivos). Es la fuente central que usan todas las pantallas y la API. |
| `DashboardService` | Indicadores del periodo a partir de `DashboardRepository` y `SeguimientoService`. |
| `MensajeErrorBd` | Utilidad: extrae el mensaje de `RAISE EXCEPTION` del `SQLException` y lo convierte en `IllegalArgumentException`. |

Patrón común: `@Service` + `@Transactional(readOnly = true)` en la clase y `@Transactional` en los métodos que escriben. Inyección por constructor. Errores de negocio con `IllegalArgumentException("…")`. Métodos auxiliares privados al final (`obtenerPorId`, `normalizarTexto`, `toResponseDto`).

### 7.4 Controladores MVC (`controller`)

| Controlador | Ruta base | Rol | Operaciones |
|---|---|---|---|
| `LoginController` | `/login`, `/seleccionar-rol`, `/inicio` | Público / autenticado | Login, selección de rol en sesión, inicio según rol. |
| `MiCuentaController` | `/mi-cuenta` | Autenticado | Ver datos, `POST /contrasena`. |
| `EstudianteController` | `/estudiantes` | ADMIN | `GET`, `POST /guardar`, `/{id}/desactivar`, `/{id}/eliminar`. |
| `DocenteController` | `/docentes` | ADMIN | Ídem. |
| `CursoController` | `/cursos` | ADMIN | Ídem. |
| `EvaluacionCursoController` | `/cursos/{idCurso}/evaluaciones` | ADMIN | `GET`, `POST /guardar`, `/{id}/eliminar`, `/clonar`. |
| `UsuarioController` | `/usuarios` | ADMIN | `GET`, `/guardar`, `/{id}/desactivar`, `/{id}/activar`, `/{id}/contrasena`. |
| `PeriodoAcademicoController` | `/periodos` | ADMIN | `GET`, `/guardar`, `/{id}/avanzar`, `/{id}/eliminar`. |
| `MallaController` | `/malla` | ADMIN | Planes, `/{id}/guardar`, prerrequisitos (agregar/quitar), estado del plan, agregar/quitar curso. |
| `SeccionAdminController` | `/secciones` | ADMIN | Listado, `/{id}/cambiar-docente`, `/{id}/calificaciones` (corrección). |
| `MatriculaController` | `/matriculas` | ADMIN | Listado, `/reporte`, `/guardar`, `/{id}`, `/inscribir`, `/inscripciones/{d}/retirar`, `/confirmar`, `/anular`, `/eliminar`. |
| `SolicitudAdminController` | `/solicitudes` | ADMIN | Listado, `/{id}/aprobar`, `/{id}/rechazar`. |
| `HistorialAcademicoController` | `/historial` | ADMIN | `/{estudianteId}?periodo=`. |
| `SeguimientoController` | `/seguimiento` | ADMIN | Listado por periodo y nivel. |
| `DashboardController` | `/dashboard/principal` | ADMIN | Indicadores. |
| `SeccionDocenteController` | `/mis-secciones/{id}` | DOCENTE | Resumen, alumnos, asistencia (abrir, ver sesión, guardar y cerrar), calificaciones, evaluaciones, reprogramaciones. |
| `CalendarioDocenteController` | `/mi-calendario` | DOCENTE | Semana (`?fecha=`). |
| `SeguimientoDocenteController` | `/mi-seguimiento` | DOCENTE | Alumnos de sus secciones. |
| `DocenteSolicitudesController` | `/mis-solicitudes` | DOCENTE | Listado, `POST /clase`, `POST /evaluacion`. |
| `AsistenciaController` | `/asistencia` | DOCENTE | Heredado: `GET` devuelve la vista `seccion/asistencia`; no se enlaza desde el menú. |
| `ModeloComunAdvice` | — | — | `@ControllerAdvice` que agrega `solicitudesPendientes` (contador del menú). |

Patrón de formulario: `@Valid @ModelAttribute("x") XRequestDto dto, BindingResult br`. Si hay errores o una `IllegalArgumentException`, se vuelve a pintar la vista con `abrirModal = true`. Si todo sale bien, *flash* `exito` y `redirect:` conservando `page`/`size`/`q`.

### 7.5 DTOs (`dto`)

- Todos son `record`. `<Entidad>RequestDto` lleva Bean Validation con mensajes en español (`@NotBlank`, `@Size` = `length` de la columna, `@Pattern` para estados). `<Entidad>ResponseDto` contiene los campos a mostrar.
- Reportes: `EstudianteReporteDto`, `DashboardDto`, `SeguimientoEstudianteDto`, `SeguimientoResumenDto`, `ResumenPeriodoDto`, etc.
- API: `PaginaDto<T>(contenido, pagina, tamanio, totalElementos, totalPaginas)` y `ErrorApiDto(fecha, estado, error, mensaje, ruta, errores)`.

---

## 8. Lógica de negocio por módulo

### 8.1 Periodos

- Estados `PLANIFICADO → EN_CURSO → CERRADO` (`avanzarEstado`). Solo un periodo `EN_CURSO` a la vez (validado en Java).
- Fechas: `fecha_fin ≥ fecha_inicio`, `fin_matricula ≥ inicio_matricula`, matrícula antes del fin y sin cruces con otros periodos.
- Editar y eliminar solo en `PLANIFICADO`; eliminar solo sin secciones ni matrículas.
- Al crear, opcionalmente se clonan los esquemas de evaluación de otro periodo (`fn_clonar_esquema_plan`).
- Al cerrar, `trg_cerrar_periodo` cierra o cancela las secciones.

### 8.2 Evaluaciones y fechas

1. El administrador define `evaluacion_curso` (curso del plan + periodo + semana + sesión + peso).
2. Los triggers replican cada evaluación en todas las secciones (`evaluacion`).
3. La fecha real la calcula `fn_fecha_evaluacion`: lunes de la semana en que inicia el periodo + (semana − 1) × 7 días + el día de la *n*-ésima franja del horario de la sección (ordenada por día y hora).
4. Si se aprueba una reprogramación, `v_evaluacion_seccion.fecha_efectiva` toma la fecha nueva.
5. `fecha_limite_notas = fecha_efectiva + 7`.

### 8.3 Matrícula e inscripción

```mermaid
stateDiagram-v2
    [*] --> REGISTRADA: crear (dentro de la ventana)
    REGISTRADA --> CONFIRMADA: confirmar (≥ 1 curso)
    REGISTRADA --> ANULADA: anular (sin cursos)
    CONFIRMADA --> ANULADA: anular (retirando antes los cursos)
    ANULADA --> REGISTRADA: volver a matricular (reactiva)
    REGISTRADA --> [*]: eliminar (nunca tuvo cursos)
```

- Una matrícula por `estudiante_plan` y periodo (`uq_matricula`). Volver a matricular reactiva la anulada.
- Si el estudiante no tiene plan activo, `crear` inserta su `estudiante_plan` en un plan `VIGENTE`.
- **Inscribir:** `MatriculaService` valida la ventana de matrícula; `fn_validar_inscripcion` valida cupo, cruces, curso repetido y prerrequisitos. Un curso retirado se reinscribe reactivando su `detalle_matricula`.
- **Retirar:** `estado = RETIRADO`, `fecha_retiro = hoy`; permitido hasta que el periodo cierre. El crédito sigue contando en `v_costo_matricula`.
- `listarSeccionesDisponibles` marca `sinCupo` y `faltaPrerrequisito` para deshabilitar el botón en la vista.

### 8.4 Calificaciones

- El docente guarda notas por sección (`guardarComoDocente`). El trigger impide registrar antes de la fecha efectiva o después de 7 días.
- El administrador corrige con `corregirComoAdmin` y motivo obligatorio. El trigger marca `fuera_de_plazo` y exige el motivo.
- Cada inserción o cambio queda en `calificacion_auditoria`.
- El promedio parcial (`promediosParciales`) y `v_resultado_curso` ponderan por peso **sin redondear** las notas parciales. La nota final se redondea; aprueba con **14**.

### 8.5 Asistencia

1. `ClaseService.claseEnCurso` determina si hay una clase en este momento (horario o reprogramación aprobada).
2. `fn_abrir_asistencia` crea la `sesion_clase` y las filas de `asistencia` (por defecto presente).
3. El docente marca presente o falta; el controlador actualiza las filas de `asistencia` con JPA.
4. **Guardar cambios y cerrar sesión** → `fn_cerrar_asistencia`; la sesión `CERRADA` es inmutable.
5. `v_resumen_asistencia` calcula el porcentaje con las sesiones cerradas.

### 8.6 Reprogramaciones y calendario

- El docente crea una `solicitud_reprogramacion`:
  - **CLASE:** horario + fecha original + fecha nueva + hora de inicio. La hora de fin la calcula el servicio con la duración del horario y rechaza si pasaría de la medianoche.
  - **EVALUACION:** evaluación sin notas + fecha nueva.
- El administrador aprueba (comentario opcional) o rechaza (comentario obligatorio). Los triggers validan todo.
- `ClaseService.clasesEntre` combina horarios semanales y solicitudes `APROBADA`: la clase sale de su fecha original y aparece en la nueva. Lo usan el calendario del docente, la asistencia y la API.

### 8.7 Seguimiento académico (riesgo)

Implementado en `SeguimientoService` sobre los datos de `SeguimientoRepository`.

| Criterio por curso del periodo | Puntos |
|---|---|
| Promedio parcial < 11, o curso cerrado y desaprobado | +3 |
| Promedio parcial < 14 | +2 |
| Asistencia < 70 % | +3 |
| Asistencia < 85 % | +1 |
| 2.ª vez o más en el curso | +1 |
| **Historial:** cada curso desaprobado antes y aún no aprobado (máximo 3) | +2 |

Nivel: **ALTO** ≥ 6, **MEDIO** 3–5, **BAJO** 1–2, sin riesgo 0. Constante `SeguimientoService.NOTA_APROBATORIA = 14`. Cada punto genera un **motivo** legible que se muestra al usuario. Lo consumen `/seguimiento`, `/mi-seguimiento`, el inicio, el dashboard y `/api/seguimiento`.

### 8.8 Historial académico

`HistorialAcademicoService.resumenPeriodo` devuelve los cursos del periodo con notas por evaluación, asistencia y estado (En curso / Aprobado / Desaprobado), además del **ponderado del ciclo** = Σ(nota final × créditos) / Σ créditos de los cursos cerrados.

### 8.9 Usuarios

- `nombre_usuario` en minúsculas (lo exige la BD; el login lo normaliza).
- Contraseña de 8 a 72 caracteres con letras y números, guardada con BCrypt.
- No se eliminan: se desactivan. Nadie se desactiva ni se quita ADMINISTRADOR a sí mismo, y siempre queda un administrador activo.
- Al editar, el orden de guardado es vincular docente → roles → desvincular, para respetar los triggers de `usuario_rol` y `usuario`.

---

## 9. Seguridad

### 9.1 Autenticación

- `DaoAuthenticationProvider` + `UsuarioSecurityService` (solo usuarios activos) + `BCryptPasswordEncoder`.
- **Web:** formulario `/login` → `/seleccionar-rol` (guarda `rolActivo` en la `HttpSession`) → `/inicio`. Si falla: `/login?error=true`. Logout: `POST /logout` → `/login?logout=true`.
- **API:** HTTP Basic, sin sesión (`STATELESS`) y sin CSRF. Las respuestas 401/403 se devuelven en JSON.

### 9.2 Cadenas de filtros

| Orden | Matcher | Reglas |
|---|---|---|
| `@Order(1)` | `/api/**` | `/api/yo/**` → autenticado; `/api/docente/**` → DOCENTE; resto → ADMINISTRADOR. |
| `@Order(2)` | resto | Ver la tabla siguiente. |

| Rutas | Acceso |
|---|---|
| `/login`, `/error`, `/css/**`, `/js/**`, `/images/**`, `/swagger-ui/**`, `/v3/api-docs/**` | Público |
| `/cursos/**`, `/estudiantes/**`, `/docentes/**`, `/dashboard/**`, `/historial/**`, `/matriculas/**`, `/malla/**`, `/periodos/**`, `/secciones/**`, `/solicitudes/**`, `/usuarios/**`, `/seguimiento/**` | ADMINISTRADOR |
| `/mis-secciones/**`, `/mis-solicitudes/**`, `/mi-calendario/**`, `/mi-seguimiento/**`, `/calificaciones/**`, `/asistencia/**` | DOCENTE |
| Cualquier otra (`/inicio`, `/mi-cuenta`, `/seleccionar-rol`) | Autenticado |

> Al crear una ruta nueva hay que agregarla en `SecurityConfig`.

### 9.3 Autorización a nivel de dato

- **Docente:** en cada ruta de sección se valida `seccion.getDocente().getId().equals(usuario.getDocente().getId())`. Si no coincide → `redirect:/inicio?error=acceso_denegado` (web) o `AccessDeniedException` → 403 (API).
- **BD:** las funciones de asistencia y los triggers de solicitudes vuelven a comprobar que el usuario sea el docente de la sección o un administrador (`fn_es_administrador`).

### 9.4 Otras medidas

- CSRF activo en la web: todo formulario POST incluye `<input type="hidden" th:name="${_csrf.parameterName}" th:value="${_csrf.token}">`.
- Thymeleaf escapa la salida por defecto (`th:text`).
- Consultas parametrizadas (JPA, `@Param`, `JdbcTemplate` con `?`): sin concatenación de SQL.
- Credenciales fuera del código (`.env`).
- Página de error propia (`error.html`) para 403/404/500, sin trazas.

---

## 10. API REST

### 10.1 Convenciones

- Base `/api`, JSON UTF-8. Documentación interactiva en **`/swagger-ui.html`** (OpenAPI en `/v3/api-docs`).
- Autenticación **HTTP Basic** con un usuario del sistema.
- Listas paginadas: parámetros `page` (desde 0), `size` y `q`. Respuesta `PaginaDto`.
- `POST` de creación → **201** + cabecera `Location`; `DELETE` → **204**.
- Nunca se devuelven entidades JPA, solo `record`.

### 10.2 Errores

```json
{
  "fecha": "2026-11-29T10:15:30-05:00",
  "estado": 409,
  "error": "Conflict",
  "mensaje": "Ya existe un curso registrado con el código: ISI001",
  "ruta": "/api/cursos",
  "errores": {}
}
```

| Causa | Código |
|---|---|
| Bean Validation (`MethodArgumentNotValidException`) | 400, con `errores` por campo |
| `IllegalArgumentException` que empieza con “No se encontró…” | 404 |
| `IllegalArgumentException` que empieza con “Ya existe…” | 409 |
| Otra `IllegalArgumentException` | 400 |
| Regla de la BD (`DataAccessException` → `MensajeErrorBd`) | 400 |
| JSON mal formado / parámetro de tipo inválido | 400 |
| Sin credenciales | 401 |
| Rol insuficiente o sección ajena | 403 |

### 10.3 Endpoints

**Mi cuenta** (cualquier usuario autenticado)

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/yo` | Usuario autenticado, roles y docente vinculado. |
| PATCH | `/api/yo/contrasena` | Cambiar la contraseña (actual, nueva y confirmación). |

**Cursos, docentes y estudiantes** (ADMINISTRADOR). Mismo patrón para `/api/cursos`, `/api/docentes` y `/api/estudiantes`:

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/{recurso}?page&size&q` | Listar paginado con búsqueda. |
| GET | `/api/{recurso}/{id}` | Obtener por id. |
| POST | `/api/{recurso}` | Registrar (201). |
| PUT | `/api/{recurso}/{id}` | Actualizar. |
| PATCH | `/api/{recurso}/{id}/estado` | Activar o desactivar (en estudiantes: ACTIVO, INACTIVO, EGRESADO o RETIRADO). |
| DELETE | `/api/{recurso}/{id}` | Eliminar si no tiene registros relacionados (204). |

**Usuarios** (ADMINISTRADOR)

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/usuarios` | Listar paginado. |
| GET | `/api/usuarios/{id}` | Obtener. |
| GET | `/api/usuarios/docentes-disponibles` | Docentes activos sin usuario. |
| POST | `/api/usuarios` | Crear (contraseña obligatoria; DOCENTE exige `idDocente`). |
| PUT | `/api/usuarios/{id}` | Actualizar (contraseña opcional). |
| PATCH | `/api/usuarios/{id}/estado` | Activar o desactivar. |
| PUT | `/api/usuarios/{id}/contrasena` | Restablecer la contraseña. |

**Matrículas** (ADMINISTRADOR)

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/matriculas?periodo&q` | Matrículas del periodo (por defecto, el que está en curso). |
| GET | `/api/matriculas/estudiantes-disponibles` | Estudiantes activos sin matrícula en el periodo. |
| GET | `/api/matriculas/{id}` | Detalle con cursos inscritos y retirados. |
| GET | `/api/matriculas/{id}/secciones-disponibles` | Secciones abiertas del plan. |
| POST | `/api/matriculas` | Registrar (REGISTRADA). |
| POST | `/api/matriculas/{id}/inscripciones` | Inscribir en una sección. |
| POST | `/api/matriculas/{id}/inscripciones/{idDetalle}/retirar` | Retirar un curso. |
| POST | `/api/matriculas/{id}/confirmar` | Confirmar. |
| POST | `/api/matriculas/{id}/anular` | Anular. |
| DELETE | `/api/matriculas/{id}` | Eliminar (registrada y sin cursos). |

**Consultas académicas** (ADMINISTRADOR)

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/periodos` | Periodos académicos. |
| GET | `/api/planes` | Planes con su resumen. |
| GET | `/api/planes/{idPlan}/cursos` | Malla del plan. |
| GET | `/api/secciones?periodo` | Secciones del periodo. |
| GET | `/api/secciones/{id}/evaluaciones` | Evaluaciones con fecha efectiva y plazo. |
| GET | `/api/secciones/{id}/notas` | Alumnos y notas. |
| GET | `/api/secciones/{id}/clases?desde&hasta` | Clases (incluye reprogramadas); por defecto, 2 semanas. |
| GET | `/api/secciones/{id}/docentes` | Historial de cambios de docente. |
| GET | `/api/estudiantes/{id}/historial` | Periodos con matrícula. |
| GET | `/api/estudiantes/{id}/historial/{idPeriodo}` | Historial del periodo. |
| GET | `/api/dashboard?periodo` | Indicadores. |

**Seguimiento y solicitudes** (ADMINISTRADOR)

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/seguimiento?periodo&nivel` | Resumen por nivel y detalle. |
| GET | `/api/seguimiento/estudiantes/{idEstudiante}` | Seguimiento de un estudiante. |
| GET | `/api/solicitudes?estado` | Listar (PENDIENTE, APROBADA o RECHAZADA). |
| POST | `/api/solicitudes/{id}/aprobar` | Aprobar (comentario opcional). |
| POST | `/api/solicitudes/{id}/rechazar` | Rechazar (comentario obligatorio). |

**Panel del docente** (DOCENTE; solo sus secciones)

| Método | Ruta | Descripción |
|---|---|---|
| GET | `/api/docente/secciones` | Mis secciones. |
| GET | `/api/docente/secciones/{id}/evaluaciones` | Evaluaciones de mi sección. |
| GET | `/api/docente/secciones/{id}/notas` | Alumnos y notas. |
| GET | `/api/docente/secciones/{id}/clases-reprogramables` | Próximas clases reprogramables. |
| GET | `/api/docente/calendario?fecha` | Mi semana. |
| GET | `/api/docente/seguimiento` | Mis alumnos con su nivel de riesgo. |
| GET | `/api/docente/solicitudes` | Mis solicitudes. |
| POST | `/api/docente/solicitudes/clase` | Pedir reprogramar una clase. |
| POST | `/api/docente/solicitudes/evaluacion` | Pedir reprogramar una evaluación. |

### 10.4 Ejemplo

```powershell
curl.exe -u cmendoza:123456 "http://localhost:8080/api/cursos?page=0&size=5&q=ISI"
```

```json
{
  "contenido": [
    { "id": 1, "codigo": "ISI001", "nombre": "Introducción a la Vida Universitaria", "tipo": "OBLIGATORIO", "activo": true }
  ],
  "pagina": 0,
  "tamanio": 5,
  "totalElementos": 1,
  "totalPaginas": 1
}
```

---

## 11. Frontend

### 11.1 Plantillas Thymeleaf

- `templates/<módulo>/<módulo>.html`. Fragmento `fragments/sidebar.html` con `sidebar(activo)` (administrador) y `sidebarDocente(activo, seccion)`.
- Formularios con `th:object`, `th:field` y errores con `th:classappend="${#fields.hasErrors('campo')} ? 'is-invalid'"`.
- Datos para el JS vía `th:attr="data-…"`. `<body th:attr="data-abrir-modal=${abrirModal}">` reabre el modal tras un error de validación.
- Título `"<Pantalla> | Khipu"`, `lang="es"`.

### 11.2 Estilos (`static/css`)

| Archivo | Uso |
|---|---|
| `main.css` | Pantallas CRUD: encabezado, `tarjeta-tabla`, etiquetas de estado, modales y tabla responsiva (en móvil se apila como tarjetas con `data-label`). |
| `sidebar.css` | Menú lateral retráctil (`con-sidebar`, `sidebar-mini`). |
| `docente.css`, `calendario.css` | Panel del docente y calendario semanal. |
| `dashboard.css`, `historial.css`, `login.css` | Pantallas específicas. |

Paleta en variables CSS: `--azul-principal #1E3A8A`, `--azul-claro #2563EB`, `--azul-hover #172554`, `--verde #16A34A`, `--amarillo #F59E0B`, `--rojo #DC2626`, `--fondo #F8FAFC`, `--texto #0F172A`, `--texto-suave #566579`, `--borde #E2E8F0`. Clases en español con BEM ligero (`tarjeta-tabla__cabecera`, `etiqueta-estado--activo`).

### 11.3 JavaScript (`static/js`)

Vanilla JS por módulo (`cursos.js`, `matriculas.js`, `malla.js`, …) dentro de `DOMContentLoaded`: abre los modales de Bootstrap, carga los datos de edición desde `data-*` y confirma las acciones con `mostrarConfirmacion(...)` antes de enviar el `form#formAccion` oculto. Otros scripts: `sidebar.js` (preferencia en `localStorage`), `filtro-tarjetas.js` (filtro en el cliente de listas en tarjetas) y `calificaciones-docente.js`.

---

## 12. Pruebas

| Clase | Tipo | Cubre |
|---|---|---|
| `SistemaEstudiantesApplicationTests` | Contexto Spring | Que la aplicación arranque. Requiere la BD y el `.env`. |
| `SeguimientoServiceTest` | Unitaria (Mockito) | 10 casos del cálculo de riesgo: sin datos, promedio desaprobatorio y crítico, asistencia, 2.ª vez, curso cerrado desaprobado, curso aprobado, desaprobados anteriores (máximo 3, sin duplicar), resumen por nivel y filtro por docente. |

```powershell
./mvnw test
```
```powershell
./mvnw test -Dtest=SeguimientoServiceTest
```

Las reglas de la BD se prueban con los casos de `datos_completos.sql` (por ejemplo, los de cupo, cruce y prerrequisito de 2027-1).

---

## 13. Convenciones de código

- Todo en español: clases en PascalCase, métodos y variables en camelCase (`listarActivos`, `codigoNormalizado`).
- Indentación de 4 espacios, llaves en la misma línea, imports explícitos.
- Nombres de servicio: `listarTodosPaginado`, `listarActivos`, `buscarPorId`, `crear`, `actualizar`, `cambiarEstado`, `eliminar`.
- Mensajes de error en español terminados en punto.
- Para agregar un módulo CRUD, copiar la forma de `Curso*` (entidad → DTOs → repositorio → servicio → controlador → plantilla → JS → entrada en el sidebar → regla en `SecurityConfig`).

---

## 14. Mantenimiento

### 14.1 Respaldo y restauración

```powershell
pg_dump -Fc -d GestorEstudiantes -f respaldo.dump
```
```powershell
pg_restore -c -d GestorEstudiantes respaldo.dump
```

### 14.2 Cambios de esquema

En la fase actual no hay scripts de migración separados:

1. Sacar un respaldo (`pg_dump`).
2. Modificar `basededatosuniversidad.sql` (y `datos_completos.sql` si afecta a los datos).
3. Reconstruir la BD con los dos scripts (sección 5.2).
4. Ajustar la entidad para que mapee exactamente la tabla o columna.

Para producción se recomienda adoptar una herramienta de migraciones (Flyway o Liquibase) antes del primer despliegue con datos reales.

### 14.3 Agregar una regla de negocio

1. Escribir `fn_validar_<regla>()` con `RAISE EXCEPTION 'Mensaje en español.'` y su `trg_validar_<regla>`.
2. En el servicio, guardar con `saveAndFlush` dentro de `try { … } catch (DataAccessException e) { throw MensajeErrorBd.comoExcepcion(e); }`.
3. El mensaje llega sin cambios a la pantalla (*flash* `error`) y a la API (400).

### 14.4 Recomendaciones para producción

- `spring.jpa.show-sql=false`, `spring.thymeleaf.cache=true` y quitar `devtools`.
- Servir detrás de HTTPS (HTTP Basic envía credenciales en cada petición).
- Cambiar las contraseñas de los usuarios de prueba o no cargar `datos_completos.sql`.
- Restringir `/swagger-ui.html` si no se quiere exponer la documentación.

---

## 15. Limitaciones conocidas y trabajo futuro

| Tema | Situación actual | Propuesta |
|---|---|---|
| Creación de secciones y horarios | No hay pantalla: se cargan por SQL. La BD ya valida apertura y horarios. | Pantalla de programación de secciones para el administrador. |
| Pagos | Tablas `pago`, `tarifa_periodo` y vista `v_costo_matricula` listas, sin pantalla ni servicio. | Módulo de pagos y estado de cuenta. |
| `SeccionDocenteController` | Todavía usa repositorios para alumnos y asistencia; `AsistenciaService` está vacío. | Mover esa lógica a `AsistenciaService` (y usar `fn_marcar_asistencia`). |
| Pruebas | Solo el cálculo de riesgo tiene pruebas unitarias. | Pruebas de servicios críticos (matrícula, calificaciones) y de integración con Testcontainers. |
| Migraciones | Reconstrucción completa de la BD en cada cambio. | Flyway o Liquibase. |
| `InitialDataConfig` | Contiene código comentado para crear un docente inicial. | Eliminarlo o completarlo. |
| Estudiantes | No tienen acceso al sistema. | Portal del estudiante (consulta de notas y horario). |
| Historial académico | Se calcula a partir de `calificacion`; no existe una tabla de historial. | Suficiente mientras el volumen sea moderado. |

---

*Khipu — Gestor universitario. Documentación técnica.*
