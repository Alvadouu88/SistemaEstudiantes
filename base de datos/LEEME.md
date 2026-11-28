# Base de datos — SistemaEstudiantes

PostgreSQL. La aplicación usa `spring.jpa.hibernate.ddl-auto=none`: el esquema lo definen estos scripts.

## Orden de ejecución

| # | Archivo | Qué hace |
|---|---------|----------|
| 1 | `basededatosuniversidad.sql` | Esquema base (tablas, triggers, vistas) y malla ISI-2026. |
| 2 | `migracion_01_reglas_academicas.sql` | Evaluaciones por curso y periodo, prerrequisitos, horarios inmutables, cupo, cruces, plazo de notas y auditoría, promedio sin redondear parciales, historial de docentes. |
| 3 | `migracion_02_solicitudes_reprogramacion.sql` | Evaluaciones solo en periodos planificados; solicitudes de reprogramación de clases y evaluaciones que aprueba el administrador. |
| 4 | `inserts.sql` | Datos de prueba (docentes, estudiantes, periodo 2026-2, sección ISI101-A). |
| — | `test_reglas.sql` | Pruebas de las reglas. Corre dentro de una transacción que se revierte. |

Instalación desde cero:

```
createdb -E UTF8 -T template0 GestorEstudiantes
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f basededatosuniversidad.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f migracion_01_reglas_academicas.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f migracion_02_solicitudes_reprogramacion.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f inserts.sql
psql -d GestorEstudiantes -f test_reglas.sql
```

Una BD existente solo necesita los pasos que le falten (por ejemplo, solo `migracion_01_…`). Antes de migrar, saca un respaldo: `pg_dump -Fc -d GestorEstudiantes -f respaldo.dump`.

Las nuevas reglas van en un archivo `migracion_NN_…sql` nuevo; no se modifican los scripts que ya se aplicaron.

## Reglas principales (migración 01)

- **Malla:** `plan_curso.creditos`, `horas_semanales` y `cantidad_sesiones` son obligatorios y mayores que 0; las sesiones son 1 o 2. Los prerrequisitos están en `plan_curso_prerrequisito` (mismo plan, sin ciclos).
- **Evaluaciones:**
  - El esquema está en `evaluacion_curso` (plan_curso + periodo, semana 1–18, sesión 1–2, pesos ≤ 100 %) y se replica solo en cada sección (`evaluacion`).
  - La fecha la calcula `fn_fecha_evaluacion`: la semana 1 es la que contiene `fecha_inicio`, y la sesión N es el N-ésimo horario de la sección.
  - Cada sección puede reprogramar su evaluación indicando un motivo.
  - La vista `v_evaluacion_seccion` muestra las fechas.
  - Para pasar el esquema a otro periodo: `fn_clonar_esquema_evaluacion` / `fn_clonar_esquema_plan`.
  - Una sección solo se abre si su esquema suma 100 %.
- **Horarios:** solo se registran mientras la sección está en `BORRADOR`; después no se pueden editar ni eliminar.
- **Matrícula** (`fn_validar_inscripcion`): la sección debe estar abierta, con cupo, sin cruce de horario, sin el mismo curso en otra sección y con los prerrequisitos aprobados. El retiro guarda `fecha_retiro` y el curso retirado sigue contando en `v_costo_matricula`.
- **Pagos:** no bloquean matrícula, asistencia ni calificaciones.
- **Notas:**
  - Se pueden registrar desde la fecha de la evaluación hasta 7 días después.
  - Fuera de ese plazo solo un usuario con rol `ADMINISTRADOR` puede hacerlo, y con `motivo_cambio`.
  - Cada cambio queda en `calificacion_auditoria`.
  - `v_resultado_curso` promedia sin redondear los parciales y redondea solo la nota final (13.5 → 14).
- **Docentes:** hay un docente por sección y se puede cambiar (debe estar activo; la sección no debe estar cancelada). Los cambios se registran en `seccion_docente_historial`.
- **Usuarios:** solo para docentes y personal administrativo. El rol `DOCENTE` exige `usuario.id_docente`.

## Reglas de la migración 02

- **Evaluaciones del curso:** solo se crean, modifican o eliminan con el periodo en `PLANIFICADO`.
- **Reprogramaciones:** el docente las solicita en `solicitud_reprogramacion` y un administrador aprueba o rechaza (rechazar exige comentario).
  - `CLASE`: mueve una clase futura (horario + fecha) a otra fecha y horas. La asistencia se abre en la nueva fecha y la fecha original queda bloqueada.
  - `EVALUACION`: nueva fecha. La fecha efectiva (`v_evaluacion_seccion`) es la de la solicitud aprobada más reciente. No se puede reprogramar si ya tiene notas.
  - Una sola solicitud pendiente por evaluación o clase; una clase solo se mueve una vez. Los datos de una solicitud no cambian después de creada.
- `v_solicitud_reprogramacion` lista las solicitudes con su sección, curso y docente.
