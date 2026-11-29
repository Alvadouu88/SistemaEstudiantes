# Base de datos — SistemaEstudiantes (Khipu)

PostgreSQL. La aplicación usa `spring.jpa.hibernate.ddl-auto=none`: el esquema lo definen estos scripts.

| Archivo | Qué hace |
|---------|----------|
| `basededatosuniversidad.sql` | **Esquema completo**: tablas, restricciones, vistas, funciones y triggers con las reglas de negocio. No contiene datos. |
| `datos_completos.sql` | **Todos los datos**: roles, 6 carreras con sus mallas, 30 docentes, 154 estudiantes, usuarios, periodos 2025-1 a 2027-1 con secciones, matrículas, notas, asistencia y solicitudes de reprogramación. |

## Crear la BD desde cero

```
createdb -E UTF8 -T template0 GestorEstudiantes
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f basededatosuniversidad.sql
psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f datos_completos.sql
```

`datos_completos.sql` se niega a correr sobre una BD que ya tiene datos. Al arrancar, la aplicación crea el usuario administrador con `BOOT_USER` / `BOOT_PASSWORD` del `.env`.

Antes de reconstruir una BD con datos, saca un respaldo: `pg_dump -Fc -d GestorEstudiantes -f respaldo.dump` (los `.dump` no se suben a git).

## Datos de prueba

- **Usuarios**: `cmendoza` (administrador y docente) y un usuario por docente (inicial + primer apellido, p. ej. `mflores`). Contraseña de todos: `123456`. `jperez` está inactivo.
- **Periodos**: 2025-1, 2025-2 y 2026-1 cerrados; 2026-2 en curso; 2027-1 planificado con la matrícula abierta (del 16/11/2026 al 12/03/2027).
- **Promociones**: 6 estudiantes por carrera con ingreso en 2025-1, 2025-2, 2026-1 y 2026-2 (EST011–EST154). Cada uno lleva los cursos de su ciclo; quien desaprueba recupera el curso cuando se dicta. Algunos alumnos tienen notas o asistencia bajas, para el seguimiento académico.
- **Notas**: todas las evaluaciones ya vencidas; en 2026-2 el examen final en plazo está registrado solo en la mitad de las secciones. La asistencia se genera para las clases de 2026-2 ya dictadas.
- **Casos de matrícula en 2027-1**: ISI101-A tiene cupo 1 (lleno), ISI102-A se cruza con ISI101-A los lunes, ISI110-A exige Matemática 1 (EST001 la desaprobó en 2026-1, EST002 la aprobó).
- Las notas, la asistencia y las solicitudes se generan hasta la fecha en que se ejecuta el script (referencia: fines de noviembre de 2026).

## Reglas principales (las valida la BD)

- **Malla**: créditos, horas y sesiones (1 o 2) obligatorios; prerrequisitos del mismo plan y sin ciclos.
- **Evaluaciones**: esquema por curso y periodo (`evaluacion_curso`, semanas 1–18, sesión 1–2, pesos ≤ 100 %), replicado en cada sección. Solo se edita con el periodo `PLANIFICADO`. Una sección solo se abre si su esquema suma 100 % y sus horarios cubren las horas del curso. Los horarios no se modifican después de creados.
- **Periodo**: `PLANIFICADO` → `EN_CURSO` → `CERRADO`. Al cerrarlo, sus secciones abiertas quedan `CERRADA` y los borradores `CANCELADA`; no se puede reabrir.
- **Matrícula**: se registra (o se reactiva si estaba anulada) solo dentro de la ventana `inicio_matricula`–`fin_matricula`. Una por estudiante, plan y periodo. Estados `REGISTRADA`, `CONFIRMADA` y `ANULADA`.
- **Inscripción** (`fn_validar_inscripcion`): sección abierta, con cupo, sin cruce de horario, sin el mismo curso en otra sección y con los prerrequisitos aprobados en periodos anteriores. El retiro guarda `fecha_retiro` y conserva el cobro (`v_costo_matricula`).
- **Notas**: se registran desde la fecha de la evaluación hasta 7 días después; fuera de ese plazo solo un administrador, con motivo. Cada cambio queda en `calificacion_auditoria`. `v_resultado_curso` promedia sin redondear los parciales y redondea la nota final (aprueba con 14).
- **Reprogramaciones**: el docente solicita mover una clase o una evaluación sin notas; el administrador aprueba o rechaza (rechazar exige comentario).
- **Usuarios**: roles `ADMINISTRADOR` y `DOCENTE`; el rol `DOCENTE` exige un docente vinculado; `nombre_usuario` en minúsculas.

## Cambios de esquema

Mientras el proyecto está en desarrollo, los cambios de esquema se hacen directamente en `basededatosuniversidad.sql` y, si afectan a los datos, en `datos_completos.sql`; luego se reconstruye la BD con los dos scripts.
