# Base de datos — SistemaEstudiantes

PostgreSQL. La aplicación usa `spring.jpa.hibernate.ddl-auto=none`: el esquema lo definen estos scripts.

## Orden de ejecución

| # | Archivo | Qué hace |
|---|---------|----------|
| 1 | `basededatosuniversidad.sql` | Esquema base (tablas, triggers, vistas) y malla ISI-2026. |
| 2 | `migracion_01_reglas_academicas.sql` | Evaluaciones por curso y periodo, prerrequisitos, horarios inmutables, cupo, cruces, plazo de notas y auditoría, promedio sin redondear parciales, historial de docentes. |
| 3 | `migracion_02_solicitudes_reprogramacion.sql` | Evaluaciones solo en periodos planificados; solicitudes de reprogramación de clases y evaluaciones que aprueba el administrador. |
| 4 | `migracion_03_coherencia_matricula.sql` | Prerrequisitos aprobados solo en periodos anteriores; quita los estados redundantes `MATRICULA` (periodo) y `CERRADA` (matrícula). |
| 5 | `migracion_04_cierre_y_ventana_matricula.sql` | Cerrar un periodo cierra sus secciones (y no se reabre); la matrícula solo se registra dentro de la ventana `inicio_matricula`–`fin_matricula`. |
| 6 | `migracion_05_usuarios.sql` | Quita el rol `ACADEMICO` (sin uso) y exige `nombre_usuario` en minúsculas. |
| 7 | `inserts.sql` | Datos de prueba (docentes, estudiantes, periodo 2026-2, sección ISI101-A). |
| 8 (opcional) | `escenario_pruebas_matricula.sql` | Escenario que se conserva para probar la matrícula desde la app: prerrequisitos de ciclo 1 → 2, periodo 2026-1 cerrado con Matemática 1 y periodo 2027-1 con secciones para probar cupo, cruces, curso repetido y prerrequisitos. Se carga una sola vez. |
| — | `test_reglas.sql` | Pruebas de las reglas sobre una BD recién creada (pasos 1–7). Corre dentro de una transacción que se revierte. |

Instalación desde cero:

```
createdb -E UTF8 -T template0 GestorEstudiantes
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f basededatosuniversidad.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f migracion_01_reglas_academicas.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f migracion_02_solicitudes_reprogramacion.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f migracion_03_coherencia_matricula.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f migracion_04_cierre_y_ventana_matricula.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f migracion_05_usuarios.sql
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
- **Usuarios:** solo para docentes y personal administrativo. El rol `DOCENTE` exige `usuario.id_docente`. Desde la migración 05 los roles son `ADMINISTRADOR` y `DOCENTE`, y `nombre_usuario` va en minúsculas.

## Reglas de la migración 02

- **Evaluaciones del curso:** solo se crean, modifican o eliminan con el periodo en `PLANIFICADO`.
- **Reprogramaciones:** el docente las solicita en `solicitud_reprogramacion` y un administrador aprueba o rechaza (rechazar exige comentario).
  - `CLASE`: mueve una clase futura (horario + fecha) a otra fecha y horas. La asistencia se abre en la nueva fecha y la fecha original queda bloqueada.
  - `EVALUACION`: nueva fecha. La fecha efectiva (`v_evaluacion_seccion`) es la de la solicitud aprobada más reciente. No se puede reprogramar si ya tiene notas.
  - Una sola solicitud pendiente por evaluación o clase; una clase solo se mueve una vez. Los datos de una solicitud no cambian después de creada.
- `v_solicitud_reprogramacion` lista las solicitudes con su sección, curso y docente.

## Reglas de la migración 03

- **Prerrequisitos:** solo cuenta un curso aprobado en un periodo que empezó antes que el de la matrícula (antes valía cualquier otro periodo, incluso uno posterior).
- **Periodo:** estados `PLANIFICADO` → `EN_CURSO` → `CERRADO`. El estado `MATRICULA` se quitó: la ventana de matrícula ya está en `inicio_matricula` / `fin_matricula`.
- **Matrícula:** estados `REGISTRADA`, `CONFIRMADA` y `ANULADA`. `CERRADA` se quitó: una matrícula de un periodo cerrado ya no se modifica. Solo hay una matrícula por estudiante, plan y periodo (`uq_matricula`); volver a matricular reactiva la anulada.

## Reglas de la migración 04

- **Cierre del periodo** (`fn_cerrar_periodo`): al pasar a `CERRADO`, sus secciones `ABIERTA` quedan `CERRADA` y las `BORRADOR` quedan `CANCELADA`. Un periodo cerrado no se puede reabrir.
- **Ventana de matrícula** (`fn_validar_matricula`): una matrícula se registra, o se reactiva si estaba anulada, solo con `fecha_matricula` entre `inicio_matricula` y `fin_matricula` y en un periodo que no está cerrado.
- **Inscripción de cursos:** también respeta esa ventana, pero la valida la aplicación (`MatriculaService`) porque depende de la fecha de hoy; así los scripts pueden cargar datos de periodos pasados. Retirar un curso se permite hasta que el periodo cierre.

## Reglas de la migración 05

- **Roles:** `ADMINISTRADOR` y `DOCENTE`. Se quitó `ACADEMICO`: ninguna ruta de la aplicación lo usaba.
- **Nombre de usuario:** se guarda en minúsculas y con al menos 4 caracteres (`ck_usuario_nombre_minusculas`), para que la unicidad no dependa de mayúsculas.

