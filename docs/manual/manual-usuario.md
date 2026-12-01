# Manual de usuario — Khipu

**Sistema de gestión y seguimiento académico**
Versión 1.0 · Noviembre 2026

---

## Contenido

- [Introducción](#introducción)
  - [¿Qué es Khipu?](#qué-es-khipu)
  - [Perfiles de usuario](#perfiles-de-usuario)
  - [Requisitos para usar el sistema](#requisitos-para-usar-el-sistema)
  - [Convenciones de este manual](#convenciones-de-este-manual)
- [Primeros pasos (todos los usuarios)](#primeros-pasos-todos-los-usuarios)
  - [Iniciar sesión](#iniciar-sesión)
  - [Elegir el rol](#elegir-el-rol)
  - [El menú lateral](#el-menú-lateral)
  - [Mi cuenta y cambio de contraseña](#mi-cuenta-y-cambio-de-contraseña)
  - [Cerrar sesión y cambiar de rol](#cerrar-sesión-y-cambiar-de-rol)
  - [Elementos comunes de las pantallas](#elementos-comunes-de-las-pantallas)
- [Parte I — Administrador](#parte-i--administrador)
  - [1. Inicio del administrador](#1-inicio-del-administrador)
  - [2. Estudiantes](#2-estudiantes)
  - [3. Historial académico del estudiante](#3-historial-académico-del-estudiante)
  - [4. Docentes](#4-docentes)
  - [5. Cursos](#5-cursos)
  - [6. Evaluaciones del curso](#6-evaluaciones-del-curso)
  - [7. Usuarios](#7-usuarios)
  - [8. Periodos académicos](#8-periodos-académicos)
  - [9. Malla curricular](#9-malla-curricular)
  - [10. Secciones](#10-secciones)
  - [11. Matrículas](#11-matrículas)
  - [12. Solicitudes de reprogramación](#12-solicitudes-de-reprogramación)
  - [13. Seguimiento académico](#13-seguimiento-académico)
  - [14. Dashboard](#14-dashboard)
- [Parte II — Docente](#parte-ii--docente)
  - [15. Mis secciones](#15-mis-secciones)
  - [16. Resumen de la sección](#16-resumen-de-la-sección)
  - [17. Alumnos](#17-alumnos)
  - [18. Asistencia](#18-asistencia)
  - [19. Evaluaciones de la sección](#19-evaluaciones-de-la-sección)
  - [20. Calificaciones](#20-calificaciones)
  - [21. Calendario](#21-calendario)
  - [22. Seguimiento de mis alumnos](#22-seguimiento-de-mis-alumnos)
  - [23. Reprogramaciones](#23-reprogramaciones)
- [Anexos](#anexos)
  - [A. Ciclo de un periodo académico](#a-ciclo-de-un-periodo-académico)
  - [B. Reglas que el sistema hace cumplir](#b-reglas-que-el-sistema-hace-cumplir)
  - [C. Cómo se calcula el riesgo académico](#c-cómo-se-calcula-el-riesgo-académico)
  - [D. Mensajes frecuentes y qué hacer](#d-mensajes-frecuentes-y-qué-hacer)
  - [E. Estados que verá en el sistema](#e-estados-que-verá-en-el-sistema)
  - [F. Glosario](#f-glosario)
  - [G. Preguntas frecuentes](#g-preguntas-frecuentes)

---

## Introducción

### ¿Qué es Khipu?

Khipu es la plataforma académica de la institución. En un solo lugar permite:

- Registrar estudiantes, docentes, cursos y planes de estudio (malla curricular).
- Organizar los periodos académicos y sus evaluaciones.
- Matricular estudiantes e inscribir sus cursos, respetando cupos, cruces de horario y prerrequisitos.
- Registrar la asistencia y las calificaciones de cada sección.
- Gestionar las reprogramaciones de clases y evaluaciones.
- Detectar a tiempo a los estudiantes en riesgo académico.

### Perfiles de usuario

| Perfil | Quién lo usa | Qué puede hacer |
|---|---|---|
| **Administrador** | Personal de la oficina académica | Gestiona toda la información: estudiantes, docentes, cursos, usuarios, periodos, malla, secciones, matrículas, solicitudes y reportes. |
| **Docente** | Profesores de la institución | Trabaja sobre **sus** secciones: asistencia, calificaciones, calendario, seguimiento de sus alumnos y solicitudes de reprogramación. |

Una misma persona puede tener los dos perfiles (por ejemplo, un coordinador que también dicta clases). En ese caso elige con qué rol trabajar al ingresar.

### Requisitos para usar el sistema

- Un navegador actualizado: Google Chrome, Microsoft Edge o Mozilla Firefox.
- Conexión a la red de la institución.
- Un usuario y contraseña entregados por la oficina académica.

El sistema también se adapta a pantallas pequeñas (tablet o celular): las tablas se muestran como tarjetas y el menú se puede ocultar.

### Convenciones de este manual

- Los textos en **negrita** son botones, opciones del menú o nombres de campos tal como aparecen en pantalla. Ejemplo: pulse **Guardar curso**.
- Las rutas de menú se escriben con flechas: **Gestión → Estudiantes**.
- El botón **⋯** (tres puntos) de cada fila abre el menú con más acciones.
- Los campos marcados con un asterisco rojo (<span style="color:#DC2626">*</span>) son obligatorios.

> 💡 **Consejo:** los recuadros como este dan recomendaciones.
>
> ⚠️ **Importante:** estos recuadros advierten de acciones que no se pueden deshacer.

---

## Primeros pasos (todos los usuarios)

### Iniciar sesión

1. Abra en el navegador la dirección del sistema que le indicó la institución.
2. Escriba su **Usuario** y su **Contraseña**.
3. Pulse **Iniciar sesión**.

![Pantalla de inicio de sesión](img/01-login.png)

Si el usuario o la contraseña no son correctos, verá el mensaje *“El usuario o la contraseña son incorrectos.”*. Revise que no tenga activadas las mayúsculas y vuelva a intentarlo. El usuario no distingue mayúsculas de minúsculas; la contraseña sí.

![Mensaje de credenciales incorrectas](img/02-login-error.png)

> 💡 Si olvidó su contraseña, comuníquese con la oficina académica: un administrador puede restablecerla.

### Elegir el rol

Al ingresar, el sistema le muestra los roles que tiene asignados. Seleccione **Administrador** o **Docente** y pulse **Continuar**. Si solo tiene un rol, igual verá esta pantalla para confirmarlo. Si la cuenta no es la suya, pulse **No soy yo, cerrar sesión**.

![Selección de rol](img/03-seleccionar-rol.png)

### El menú lateral

Todas las pantallas tienen un menú a la izquierda:

- **Arriba:** el logo (vuelve al inicio) y el botón **☰**, que contrae el menú para dejar solo los íconos y ganar espacio. El sistema recuerda su preferencia.
- **Al centro:** las opciones de su rol, agrupadas. La opción en la que se encuentra aparece resaltada.
- **Abajo:** su nombre de usuario, **Mi cuenta**, **Cambiar rol** y **Cerrar sesión**.

![Menú lateral contraído (solo íconos)](img/11-sidebar-mini.png)

### Mi cuenta y cambio de contraseña

En **Mi cuenta** verá su usuario, nombre, roles, el docente al que está vinculado (si corresponde) y el rol con el que está trabajando.

Para cambiar su contraseña:

1. Escriba su **Contraseña actual**.
2. Escriba la **Contraseña nueva** y repítala en **Confirmar contraseña nueva**.
3. Pulse **Cambiar contraseña**.

La contraseña nueva debe tener **entre 8 y 72 caracteres** y **combinar letras y números**, y tiene que ser distinta de la actual.

![Mi cuenta](img/04-mi-cuenta.png)

### Cerrar sesión y cambiar de rol

- **Cerrar sesión:** termina su sesión. Hágalo siempre al terminar, sobre todo en computadoras compartidas.
- **Cambiar rol:** vuelve a la pantalla de selección de rol sin cerrar sesión (solo es útil si tiene los dos roles).

### Elementos comunes de las pantallas

Las pantallas de gestión siguen el mismo diseño, así que lo que aprenda en una le sirve para las demás:

| Elemento | Para qué sirve |
|---|---|
| Botón azul arriba a la derecha (**+ Añadir…**, **+ Nuevo…**) | Abre el formulario para registrar un elemento nuevo. |
| Buscador de la tabla | Filtra la lista por código, nombre, documento o correo. |
| **Editar** | Abre el mismo formulario con los datos cargados para modificarlos. |
| Botón **⋯** | Muestra más acciones de la fila (por ejemplo **Desactivar** o **Ver historial**). |
| Paginación (**Anterior 1 2 3 Siguiente**) | Recorre las páginas de la lista (10 registros por página). |
| Mensajes verdes y rojos | Confirman que la acción se realizó o explican por qué no se pudo. |
| Ventana **Confirmar acción** | Aparece antes de desactivar, eliminar o cerrar algo. Lea el mensaje antes de pulsar **Confirmar**. |

Si un formulario tiene errores, el sistema **no lo cierra**: marca en rojo los campos con problema y explica cada error debajo del campo.

---

# Parte I — Administrador

El menú del administrador tiene cuatro bloques:

| Bloque | Opciones |
|---|---|
| (Inicio) | **Inicio** |
| **Gestión** | Estudiantes, Docentes, Cursos, Usuarios |
| **Académico** | Periodos académicos, Malla curricular, Secciones, Matrículas, Solicitudes |
| **Reportes** | Seguimiento, Dashboards |

> 💡 **Orden recomendado para preparar un periodo nuevo:**
> 1. Registrar o revisar **cursos** y la **malla curricular**.
> 2. Crear el **periodo académico** (con fechas de clases y de matrícula).
> 3. Definir las **evaluaciones** de cada curso en el periodo (o copiarlas de uno anterior).
> 4. Revisar las **secciones** y sus docentes.
> 5. Durante la ventana de matrícula, **matricular** a los estudiantes.
> 6. **Iniciar** el periodo y, al terminar, **cerrarlo**.

## 1. Inicio del administrador

Es la primera pantalla después de elegir el rol. Muestra el periodo en curso, si la matrícula está abierta o cerrada y un bloque **Requiere tu atención** con:

- **Solicitudes de reprogramación** por aprobar o rechazar.
- **Estudiantes en riesgo** (alto y medio).
- **Evaluaciones con notas por registrar** dentro del plazo.

Debajo hay contadores generales: estudiantes activos, matriculados en el periodo, docentes activos y cursos activos. Pulse cualquier tarjeta para ir a la pantalla correspondiente.

![Inicio del administrador](img/10-admin-inicio.png)

## 2. Estudiantes

**Gestión → Estudiantes** muestra el directorio de alumnos con su código, documento, nombre, contacto y estado.

![Lista de estudiantes](img/20-estudiantes.png)

### Registrar un estudiante

1. Pulse **+ Añadir estudiante**.
2. Complete el formulario:
   - **Código universitario**<span style="color:#DC2626">*</span> (único; se guarda en mayúsculas).
   - **Tipo documento**<span style="color:#DC2626">*</span> (DNI, Carné de Extranjería, Pasaporte u Otro) y **N° documento**<span style="color:#DC2626">*</span>.
   - **Nombres**<span style="color:#DC2626">*</span> y **Apellidos**<span style="color:#DC2626">*</span>.
   - **Fecha nacimiento**, **Correo electrónico** y **Teléfono** (opcionales).
   - **Situación del alumno**<span style="color:#DC2626">*</span>: Activo, Inactivo, Egresado o Retirado.
3. Pulse **Guardar estudiante**.

![Formulario de nuevo estudiante](img/21-estudiantes-modal.png)

### Editar, ver historial o desactivar

- **Editar** abre el formulario con los datos del estudiante.
- En el menú **⋯** están **Ver historial** (ver la [sección 3](#3-historial-académico-del-estudiante)) y **Desactivar**.

![Menú de acciones de un estudiante](img/22-estudiantes-menu.png)

> ⚠️ Solo los estudiantes en situación **Activo** pueden matricularse. Los inactivos, egresados o retirados se conservan con todo su historial.

## 3. Historial académico del estudiante

Se abre desde **Estudiantes → ⋯ → Ver historial**. Para cada periodo muestra:

- **Resumen general:** cursos matriculados, créditos, ponderado del ciclo, horas semanales, ciclo relativo y estado de la matrícula.
- **Lista de cursos** con su situación: *En curso*, *Aprobado* o *Desaprobado*. Pulse un curso para desplegar el detalle de sus notas y su asistencia.

Use el selector **Periodo** para revisar periodos anteriores. El ponderado indica cuántos cursos ya están cerrados (por ejemplo, *“con 3 de 6 cursos cerrados”*).

![Historial académico](img/23-historial.png)

## 4. Docentes

**Gestión → Docentes** funciona igual que Estudiantes. El formulario pide **Código**, **Tipo documento**, **N° documento**, **Nombres**, **Apellidos**, **Correo electrónico**, **Teléfono** y la casilla **Docente activo**.

![Lista de docentes](img/24-docentes.png)

![Formulario de nuevo docente](img/25-docentes-modal.png)

> 💡 Para que un docente pueda entrar al sistema necesita un **usuario**. Si aún no lo tiene, créelo desde el menú **⋯ → Crear usuario** del docente (abre la pantalla Usuarios con el docente ya elegido) o directamente desde [Usuarios](#7-usuarios).
>
> ⚠️ Un docente inactivo no puede asignarse a nuevas secciones.

## 5. Cursos

**Gestión → Cursos** es el catálogo de asignaturas de la institución.

![Catálogo de cursos](img/26-cursos.png)

Para registrar un curso pulse **+ Añadir curso** y complete:

- **Código del curso**<span style="color:#DC2626">*</span> (único, hasta 30 caracteres).
- **Nombre del curso**<span style="color:#DC2626">*</span>.
- **Tipo**<span style="color:#DC2626">*</span>: **OBLIGATORIO** o **ELECTIVO**.
- **Curso activo**.

![Formulario de nuevo curso](img/27-cursos-modal.png)

En el menú **⋯** de cada curso encontrará **Evaluaciones** (ver la sección siguiente) y **Desactivar**.

> 💡 Los créditos, horas y sesiones semanales no se definen aquí sino en la **malla curricular**, porque pueden variar de un plan de estudios a otro.

## 6. Evaluaciones del curso

Se abre desde **Cursos → ⋯ → Evaluaciones**. Aquí se define el **esquema de evaluación** del curso en un periodo (por ejemplo: PC1 20 %, Parcial 30 %, PC2 20 %, Final 30 %). El esquema se aplica automáticamente a **todas las secciones** del curso en ese periodo.

![Evaluaciones de un curso](img/28-evaluaciones.png)

### Agregar una evaluación

1. Elija el **Periodo** en el selector superior (y el plan, si el curso pertenece a varios).
2. Pulse **+ Añadir evaluación**.
3. Complete **Código** (por ejemplo `PC1`), **Nombre**, **Peso (%)**, **Semana** (1 a 18) y **Sesión** (1 o 2, según cuántas clases semanales tenga el curso).
4. Pulse **Guardar evaluación**.

La **fecha** de cada evaluación no se escribe: el sistema la calcula con la semana, la sesión y el horario de cada sección.

### Copiar el esquema de otro periodo

Si el curso no tiene evaluaciones en el periodo, elija **Copiar de …** con el periodo de origen y pulse **Copiar esquema**.

> ⚠️ **Reglas importantes:**
> - La **suma de pesos debe ser 100 %** para que las secciones puedan abrirse. El sistema muestra la suma actual.
> - Las evaluaciones solo se crean, modifican o eliminan mientras el periodo está **PLANIFICADO**.
> - No se puede eliminar una evaluación que ya tiene notas.

## 7. Usuarios

**Gestión → Usuarios** administra quién puede entrar al sistema.

![Lista de usuarios](img/29-usuarios.png)

### Crear un usuario

1. Pulse **+ Nuevo usuario**.
2. Complete:
   - **Nombre de usuario** (se guarda en minúsculas; con él se inicia sesión).
   - **Nombre a mostrar**.
   - **Contraseña inicial**: de 8 a 72 caracteres, con letras y números.
   - **Roles**: marque **Administrador**, **Docente** o ambos.
   - **Docente vinculado**: obligatorio si marca el rol Docente.
   - **Usuario activo**.
3. Pulse **Guardar**.

![Formulario de nuevo usuario](img/30-usuarios-modal.png)

### Otras acciones (menú ⋯)

- **Restablecer contraseña:** asigna una contraseña nueva (por ejemplo, cuando alguien la olvidó). Comuníquesela a la persona y pídale que la cambie desde **Mi cuenta**.
- **Desactivar / Activar:** un usuario desactivado no puede iniciar sesión.

> ⚠️ **Reglas de usuarios:**
> - Los usuarios **no se eliminan**, solo se desactivan, porque quedan registrados en matrículas, notas y auditorías.
> - El rol **Docente** exige un docente vinculado y, a la inversa, un usuario vinculado a un docente debe tener el rol Docente.
> - Cada docente puede tener **un solo** usuario.
> - Nadie puede desactivarse ni quitarse el rol Administrador a sí mismo.
> - Siempre debe quedar **al menos un administrador activo**.

## 8. Periodos académicos

**Académico → Periodos académicos** lista los periodos (por ejemplo `2026-2`) con sus fechas de clases, la ventana de matrícula, el estado, la cantidad de secciones y cuántos cursos tienen evaluaciones.

![Periodos académicos](img/40-periodos.png)

### Crear un periodo

1. Pulse **+ Nuevo periodo**.
2. Complete **Código**, **Inicio del periodo**, **Fin del periodo**, **Inicio de matrícula** y **Fin de matrícula**.
3. Opcional: en **Copiar evaluaciones de otro periodo**, elija un periodo para traer el esquema de evaluaciones de todos sus cursos.
4. Pulse **Guardar periodo**.

![Formulario de nuevo periodo](img/41-periodos-modal.png)

Las fechas deben ser coherentes: el fin no puede ser anterior al inicio, la matrícula debe terminar antes del fin del periodo y las fechas no pueden cruzarse con las de otro periodo.

### Avanzar el estado

Cada periodo pasa por tres estados (ver el [Anexo A](#a-ciclo-de-un-periodo-académico)):

- **Iniciar periodo:** de PLANIFICADO a EN CURSO. Solo puede haber **un periodo en curso** a la vez.
- **Cerrar periodo:** de EN CURSO a CERRADO. También **cierra todas sus secciones**.

> ⚠️ Un periodo cerrado **no se puede reabrir**. Antes de cerrarlo, verifique que todas las notas estén registradas.
>
> Solo se pueden **editar** y **eliminar** periodos PLANIFICADOS, y se eliminan únicamente si aún no tienen secciones ni matrículas.

## 9. Malla curricular

**Académico → Malla curricular** muestra los planes de estudio como tarjetas con su estado, carrera, cantidad de cursos, créditos y ciclos. Use **Buscar plan** y el filtro **Estado** para encontrar uno.

![Planes de estudio](img/42-malla-planes.png)

Al pulsar un plan verá sus cursos ordenados por ciclo, con créditos, horas semanales, sesiones y prerrequisitos. Puede filtrar por **Buscar curso**, **Ciclo** y **Prerrequisitos**.

![Cursos de un plan de estudios](img/43-malla-plan.png)

### Acciones disponibles

| Acción | Cómo |
|---|---|
| Agregar un curso a la malla | **+ Agregar curso**: elija el **Curso del catálogo**, su **Ciclo**, **Créditos**, **Horas/sem.** y **Sesiones** por semana. |
| Modificar créditos, horas o sesiones | En la fila del curso, **Editar**. |
| Agregar un prerrequisito | **⋯ → Agregar prerrequisito**: elija el **Curso que se debe aprobar antes**. |
| Quitar un prerrequisito | Pulse la **×** del prerrequisito. |
| Quitar un curso de la malla | **⋯ → Quitar de la malla**. |
| Cambiar el estado del plan | Menú del plan: **Vigente**, **Borrador** o **Inactivo**. |

> ⚠️ El curso y su prerrequisito deben pertenecer al mismo plan, y no se permiten prerrequisitos circulares (A exige B y B exige A). Solo se pueden matricular estudiantes nuevos en planes **VIGENTES**.

## 10. Secciones

**Académico → Secciones** muestra, para el periodo elegido, una tarjeta por curso con su docente, ocupación (matriculados / cupo), cantidad de secciones y plan. Use **Buscar curso** para filtrar.

![Secciones del periodo por curso](img/44-secciones.png)

Al abrir un curso verá sus secciones con docente, matriculados, estado y dos acciones:

![Secciones de un curso](img/45-secciones-curso.png)

### Cambiar el docente de una sección

1. Pulse **Cambiar docente**.
2. Elija el **Nuevo docente** (solo aparecen los activos) y escriba el **Motivo**.
3. Pulse **Cambiar docente**.

El nuevo docente toma la sección de inmediato. Lo que registró el docente anterior (asistencia y notas) conserva a su autor.

![Cambiar docente](img/46-cambiar-docente.png)

### Corregir notas (fuera del plazo)

El botón **Notas** abre la **Corrección de notas** de la sección. El administrador puede corregir calificaciones aunque el plazo del docente haya vencido, pero **debe escribir el motivo**. Cada cambio queda en la **Auditoría de notas** (quién, cuándo, valor anterior, valor nuevo y motivo). Más abajo está el historial de **Cambios de docente**.

![Corrección de notas y auditoría](img/47-correccion-notas.png)

> 💡 La programación de secciones y horarios de cada periodo la carga el área de sistemas. Los horarios **no se modifican** una vez creados; si una clase puntual necesita moverse, se usa una [solicitud de reprogramación](#12-solicitudes-de-reprogramación).

## 11. Matrículas

**Académico → Matrículas** muestra las matrículas del periodo elegido con el estudiante, su plan, cantidad de cursos, créditos, fecha y estado. En la parte superior se indica si la ventana de matrícula está abierta o cerrada.

![Matrículas del periodo en curso](img/48-matriculas.png)

![Matrículas de un periodo con la matrícula abierta](img/49-matriculas-2027.png)

### Paso 1 — Registrar la matrícula

1. Elija el periodo y pulse **Nueva matrícula**.
2. Busque al **Estudiante**.
3. Si el estudiante aún no tiene plan de estudios, elija el **Plan de estudios al que ingresa** (solo planes vigentes).
4. Pulse **Matricular**. La matrícula queda en estado **REGISTRADA**.

![Nueva matrícula](img/50-matricula-nueva.png)

### Paso 2 — Inscribir los cursos

Pulse **Ver cursos** en la matrícula. La pantalla tiene dos partes:

- **Cursos inscritos:** los cursos que ya tiene, con sección, docente, horario, créditos y estado.
- **Secciones disponibles:** las secciones abiertas de su plan. Pulse **Inscribir** en la que corresponda. Puede filtrar por ciclo o buscar por curso, sección o docente.

Al inscribir, el sistema valida el **cupo**, los **cruces de horario**, que no esté ya en otra sección del mismo curso y los **prerrequisitos**. Si falta un prerrequisito, la sección lo indica en rojo (*“Falta aprobar: …”*) y el botón cambia a **Falta requisito**.

![Detalle de la matrícula e inscripción de cursos](img/51-matricula-detalle.png)

### Paso 3 — Confirmar

Cuando el estudiante tenga al menos un curso, pulse **Confirmar matrícula**. El estado pasa a **CONFIRMADA**.

### Retirar, anular o eliminar

| Acción | Cuándo usarla |
|---|---|
| **Retirar** un curso | El estudiante deja un curso. Se permite hasta que cierre el periodo. El curso queda como *RETIRADO* y **conserva su cobro**. Si luego se vuelve a inscribir, se reactiva. |
| **Anular** la matrícula | El estudiante no llevará el periodo. Primero retire todos sus cursos. |
| **Eliminar** la matrícula | Solo para una matrícula REGISTRADA que nunca tuvo cursos (por ejemplo, creada por error). |

> ⚠️ **Ventana de matrícula:** matricular e inscribir cursos solo es posible entre el **inicio** y el **fin de matrícula** del periodo. Retirar cursos se puede hasta que el periodo se cierre.
>
> 💡 Cada estudiante tiene **una sola matrícula por periodo**. Si se anuló y el estudiante vuelve, al matricularlo de nuevo se reactiva la misma matrícula.

## 12. Solicitudes de reprogramación

Los docentes no mueven clases ni evaluaciones por su cuenta: envían una solicitud y el administrador la resuelve en **Académico → Solicitudes**. El número junto a la opción del menú indica cuántas hay pendientes.

![Solicitudes de reprogramación](img/52-solicitudes.png)

Cada tarjeta muestra el tipo (**CLASE** o **EVALUACIÓN**), la sección, el docente, la fecha y hora actuales, el **cambio** solicitado y el **motivo**. Use las pestañas **Pendientes**, **Aprobadas**, **Rechazadas** y **Todas** para filtrar.

- **Aprobar:** la nueva fecha **rige de inmediato** en el calendario del docente y para el registro de asistencia y notas. Puede escribir un comentario opcional.
- **Rechazar:** debe indicar el **motivo del rechazo**, que el docente verá en su pantalla.

> ⚠️ No se puede aprobar una solicitud si la nueva fecha ya pasó, si la evaluación ya tiene notas o si la clase original ya tiene asistencia registrada.

## 13. Seguimiento académico

**Reportes → Seguimiento** identifica a los estudiantes con posibles dificultades según sus calificaciones, su asistencia y los cursos desaprobados que arrastran.

![Seguimiento académico](img/60-seguimiento.png)

- Arriba hay cuatro contadores: **Riesgo alto**, **Riesgo medio**, **Riesgo bajo** y **Sin riesgo**.
- El enlace **¿Cómo se calcula el nivel de riesgo?** despliega la explicación del puntaje (detallada en el [Anexo C](#c-cómo-se-calcula-el-riesgo-académico)).
- La tabla muestra cada estudiante con su nivel, puntaje, promedio, asistencia y los **motivos** concretos (por ejemplo *“Asistencia crítica en Matemática 1 (60 %)”*).
- Filtre por nivel o busque por código, nombre o curso. Cambie de periodo con el selector superior.

![Explicación del cálculo de riesgo](img/61-seguimiento-calculo.png)

> 💡 Use esta lista para coordinar tutorías: empiece por los de **riesgo alto** y revise su historial desde **Acciones**.

## 14. Dashboard

**Reportes → Dashboards** resume el periodo elegido con indicadores clave:

- **Estudiantes matriculados** e inscripciones a cursos.
- **Secciones abiertas** (y cuántas siguen en borrador).
- **Ocupación de cupos**.
- **Promedio general**.
- **Porcentaje de aprobados**.
- **Alumnos en riesgo**, con acceso directo a **Ver seguimiento**.

Más abajo muestra las **notas pendientes** de registrar, los **pendientes del administrador**, el **rendimiento por curso** (promedio y aprobados por curso, distribución de promedios) y accesos a **otros reportes**, como el de matrículas.

![Dashboard](img/62-dashboard.png)

---

# Parte II — Docente

El menú del docente tiene cuatro opciones generales y, cuando entra a una sección, un bloque adicional con las opciones de esa sección:

| Opción | Para qué sirve |
|---|---|
| **Mis secciones** | Ver sus secciones abiertas y entrar a cada una. |
| **Calendario** | Ver sus clases y evaluaciones de la semana. |
| **Seguimiento** | Ver a sus alumnos en riesgo. |
| **Reprogramaciones** | Pedir que se mueva una clase o una evaluación. |
| *Sección →* **Resumen**, **Alumnos**, **Asistencia**, **Evaluaciones**, **Calificaciones** | Trabajar dentro de una sección. |

> ⚠️ Usted solo ve y modifica **sus propias secciones**. Si intenta abrir una sección de otro docente, el sistema le devuelve al inicio con un aviso de acceso denegado.

## 15. Mis secciones

Es la pantalla de inicio del docente. Muestra una tarjeta por cada sección abierta del periodo, con el curso, el periodo, la **próxima clase**, la cantidad de matriculados, el cupo y el ciclo. Pulse una tarjeta para entrar a la sección.

![Mis secciones](img/70-docente-inicio.png)

## 16. Resumen de la sección

Muestra la próxima clase y su aula, los detalles académicos (periodo, estado, alumnos/cupo, créditos y horas semanales) y la lista de evaluaciones con su peso y fecha. El botón **Ir a asistencia** lleva directamente al registro de asistencia.

![Resumen de la sección](img/71-seccion-resumen.png)

## 17. Alumnos

Lista de los alumnos inscritos en la sección con su código, nombre, correo y estado. Use **Buscar alumno** para encontrar a alguien rápidamente.

![Alumnos de la sección](img/72-seccion-alumnos.png)

## 18. Asistencia

La asistencia **solo se registra durante el horario de la clase**. Fuera de ese horario, la pantalla muestra el aviso *“Fuera de horario de clases”* y la próxima clase.

![Control de asistencia fuera de horario](img/73-asistencia.png)

### Tomar asistencia

1. Durante la clase, entre a **Asistencia**. Verá el recuadro **Clase en curso**.
2. Opcional: escriba el **Tema de la sesión**.
3. Pulse **Abrir asistencia**. Se crea la sesión con la lista de alumnos.
4. Marque a cada alumno como **Presente** o **Falta**.
5. Pulse **Guardar cambios y cerrar sesión**.

En el **Historial de sesiones** puede pulsar **Ver detalle** para consultar una sesión pasada.

![Detalle de una sesión de asistencia](img/74-asistencia-sesion.png)

> ⚠️ Al cerrar la sesión, la asistencia queda registrada y **ya no se puede modificar**. Revise la lista antes de guardar.
>
> 💡 Si una clase fue reprogramada, la asistencia se toma en la **nueva** fecha y hora.

## 19. Evaluaciones de la sección

Muestra las evaluaciones definidas por la oficina académica para el curso: código, nombre, peso, semana y sesión, **fecha** (calculada con su horario) y el estado del **registro de notas**:

- **Abierto hasta dd/mm:** puede registrar notas hasta esa fecha.
- **Cerrado:** el plazo venció o aún no llega la fecha.

![Evaluaciones de la sección](img/75-seccion-evaluaciones.png)

> 💡 El docente no crea ni modifica evaluaciones. Si necesita cambiar la fecha de una, pida una [reprogramación](#23-reprogramaciones).

## 20. Calificaciones

La tabla muestra a cada alumno con una columna por evaluación (con su peso y fecha) y el **promedio de lo calificado** hasta el momento.

![Registro de calificaciones](img/76-calificaciones.png)

### Registrar notas

1. Escriba las notas en las columnas que estén abiertas (de **0 a 20**; se admiten decimales).
2. Pulse **Guardar calificaciones**.

> ⚠️ **Plazo de notas:** cada evaluación se califica **desde su fecha hasta 7 días después**. Pasado ese plazo, la columna se bloquea y solo un administrador puede corregir la nota, indicando el motivo.
>
> 💡 El promedio se calcula con los pesos de las evaluaciones y **no se redondean** las notas parciales. La nota aprobatoria es **14**.

## 21. Calendario

Muestra su semana de lunes a sábado, de 08:00 a 24:00, con todas sus clases (curso, código, sección y aula) y las evaluaciones programadas. Las clases reprogramadas aparecen en su nueva fecha y se cuentan arriba como **reprogramada(s)**.

- Use las flechas para ir a la **semana anterior** o a la **semana siguiente**, y **Hoy** para volver a la semana actual.

![Calendario semanal del docente](img/77-calendario.png)

## 22. Seguimiento de mis alumnos

Lista a los alumnos de **sus secciones** con su nivel de riesgo, su promedio y su asistencia **en sus cursos**, y los motivos considerando todo su historial. Filtre por nivel para concentrarse en quienes necesitan más apoyo. El cálculo es el mismo que usa la oficina académica ([Anexo C](#c-cómo-se-calcula-el-riesgo-académico)).

![Seguimiento de mis alumnos](img/78-mi-seguimiento.png)

## 23. Reprogramaciones

Si necesita mover una clase o una evaluación (por ejemplo, por un feriado o una actividad académica), envíe una solicitud a la oficina académica.

1. En **Reprogramaciones**, elija el curso en **¿De qué curso quieres reprogramar?**.

   ![Elegir el curso a reprogramar](img/79-mis-solicitudes.png)

2. Complete uno de los dos formularios:
   - **Una clase:** elija la **Clase a mover** (solo aparecen las próximas), la **Nueva fecha**, la **Hora de inicio** y el **Motivo**. La hora de fin se calcula sola con la duración de la clase.
   - **Una evaluación:** elija la **Evaluación** (solo las que aún no tienen notas), la **Nueva fecha** y el **Motivo**.
3. Pulse **Enviar solicitud**. Queda como **PENDIENTE** en **Mis solicitudes**.

![Formularios para reprogramar una clase o una evaluación](img/80-mis-solicitudes-form.png)

Cuando el administrador la resuelva verá el estado **APROBADA** (y el cambio aparecerá en su calendario) o **RECHAZADA** con el motivo.

> ⚠️ La nueva fecha no puede ser anterior a hoy y debe estar dentro del periodo. No se puede mover una clase que ya tiene asistencia, una evaluación que ya tiene notas ni algo que ya tenga una solicitud pendiente.

---

# Anexos

## A. Ciclo de un periodo académico

```
  PLANIFICADO  ──── Iniciar periodo ────▶  EN CURSO  ──── Cerrar periodo ────▶  CERRADO
```

| Qué se puede hacer | PLANIFICADO | EN CURSO | CERRADO |
|---|:---:|:---:|:---:|
| Editar fechas del periodo | ✅ | ❌ | ❌ |
| Crear, editar o eliminar evaluaciones | ✅ | ❌ | ❌ |
| Matricular e inscribir cursos (*) | ✅ | ✅ | ❌ |
| Retirar cursos | ✅ | ✅ | ❌ |
| Registrar asistencia | ❌ | ✅ | ❌ |
| Registrar notas (en su plazo) | ❌ | ✅ | ❌ |
| Solicitar y aprobar reprogramaciones | ❌ | ✅ | ❌ |
| Consultar historial y reportes | ✅ | ✅ | ✅ |

(*) Solo dentro de la **ventana de matrícula** (entre el inicio y el fin de matrícula), que normalmente empieza cuando el periodo está planificado.

- Solo puede haber **un periodo en curso** a la vez.
- Al cerrar un periodo se cierran sus secciones. **Un periodo cerrado no se reabre.**

**Ciclo de una matrícula:**

```
  REGISTRADA ── Confirmar (con ≥ 1 curso) ──▶ CONFIRMADA
      │                                          │
      └──── Anular (sin cursos) ──▶ ANULADA ◀────┘ (retirando antes todos los cursos)
```

**Ciclo de una solicitud de reprogramación:** PENDIENTE → APROBADA o RECHAZADA.

## B. Reglas que el sistema hace cumplir

El sistema revisa estas reglas automáticamente y no permite guardar si no se cumplen.

**Matrícula e inscripción**

| Regla | Detalle |
|---|---|
| Ventana de matrícula | Solo se matricula e inscribe entre el inicio y el fin de matrícula del periodo. |
| Estudiante activo | Solo se matriculan estudiantes en situación Activo. |
| Una matrícula por periodo | Un estudiante tiene una sola matrícula en cada periodo. |
| Cupo | No se puede inscribir en una sección llena. |
| Cruce de horario | No se puede inscribir en dos secciones que se superponen. |
| Curso repetido | No se puede estar en dos secciones del mismo curso en el mismo periodo. |
| Prerrequisitos | Hay que haber aprobado antes los cursos que exige la malla. |
| Curso del plan | Solo se inscriben cursos del plan de estudios del estudiante. |

**Evaluaciones y notas**

| Regla | Detalle |
|---|---|
| Esquema por curso y periodo | Las evaluaciones se definen para el curso y se aplican a todas sus secciones. |
| Suma de pesos | Debe llegar a 100 % para abrir secciones y nunca puede superarlo. |
| Edición | Solo con el periodo PLANIFICADO. |
| Escala | Notas de 0 a 20. Nota aprobatoria: **14**. |
| Plazo del docente | Desde la fecha de la evaluación hasta **7 días después**. |
| Corrección fuera de plazo | Solo el administrador, con motivo obligatorio. Queda en la auditoría. |
| Promedio | Ponderado por pesos, sin redondear las notas parciales. |

**Secciones, horarios y asistencia**

| Regla | Detalle |
|---|---|
| Un docente por sección | El cambio de docente requiere un motivo y queda registrado. |
| Horarios fijos | El horario de una sección no se modifica una vez creado; los cambios puntuales se hacen con reprogramaciones. |
| Asistencia en horario | Solo se abre durante la clase. Una sesión cerrada no se modifica. |

**Usuarios y periodos**

| Regla | Detalle |
|---|---|
| Contraseñas | 8 a 72 caracteres, con letras y números. |
| Siempre un administrador | No se puede dejar el sistema sin un administrador activo. |
| Periodos sin cruces | Las fechas de dos periodos no pueden superponerse. |

## C. Cómo se calcula el riesgo académico

Cada estudiante suma puntos por **cada curso del periodo** y por su **historial**:

| Situación en un curso del periodo | Puntos |
|---|:---:|
| Promedio menor a 11, o curso cerrado y desaprobado | +3 |
| Promedio menor a 14 (y no menor a 11) | +2 |
| Asistencia menor al 70 % | +3 |
| Asistencia menor al 85 % (y no menor al 70 %) | +1 |
| Lleva el curso por segunda vez o más | +1 |

| Historial | Puntos |
|---|:---:|
| Por cada curso desaprobado en periodos anteriores que aún no aprueba (máximo 3 cursos) | +2 |

**Nivel según el puntaje total:**

| Puntaje | Nivel |
|---|---|
| 6 o más | 🔴 **Riesgo alto** |
| 3 a 5 | 🟠 **Riesgo medio** |
| 1 a 2 | 🔵 **Riesgo bajo** |
| 0 | 🟢 **Sin riesgo** |

**Ejemplo:** un alumno con promedio 12 en Matemática 1 (+2), 65 % de asistencia en ese curso (+3) y un curso desaprobado del ciclo anterior que aún no aprueba (+2) suma **7 puntos**: **riesgo alto**.

El mismo cálculo se usa en Seguimiento (administrador), Seguimiento de mis alumnos (docente), el Inicio y el Dashboard.

## D. Mensajes frecuentes y qué hacer

| Mensaje | Qué significa | Qué hacer |
|---|---|---|
| *El usuario o la contraseña son incorrectos.* | Los datos de acceso no coinciden o el usuario está desactivado. | Revise mayúsculas y vuelva a intentar. Si persiste, pida a un administrador que restablezca su contraseña. |
| *Ya existe un curso registrado con el código: …* (o estudiante, docente, usuario, periodo) | El código ya está en uso. | Use otro código o busque el registro existente. |
| *La matrícula del periodo … es del … al …* | Está fuera de la ventana de matrícula. | Revise las fechas en Periodos académicos. |
| *Solo se pueden matricular estudiantes activos.* | El estudiante está inactivo, egresado o retirado. | Cambie su situación en Estudiantes, si corresponde. |
| *La sección no tiene cupos disponibles (x de y).* | La sección está llena. | Elija otra sección del curso. |
| *Cruce de horario con …* | La sección se superpone con un curso ya inscrito. | Elija otra sección o retire el curso que se cruza. |
| *Falta aprobar el prerrequisito: …* | El estudiante no aprobó el curso previo. | Inscriba primero el prerrequisito. |
| *El estudiante ya está inscrito en otra sección de este curso…* | Ya lleva ese curso en el periodo. | Retire la otra sección si desea cambiarla. |
| *Inscribe al menos un curso antes de confirmar la matrícula.* | La matrícula está vacía. | Inscriba un curso y luego confirme. |
| *La matrícula tiene cursos inscritos: retíralos antes de anularla.* | No se anula una matrícula con cursos. | Retire los cursos y luego anule. |
| *La suma de pesos del curso no puede superar 100 %…* | Las evaluaciones exceden el 100 %. | Ajuste los pesos. |
| *Solo se pueden crear o modificar evaluaciones en periodos planificados.* | El periodo ya empezó. | Las evaluaciones quedan fijas. Para mover una fecha, use una reprogramación. |
| *Aún no se pueden registrar notas: la evaluación es el …* | La evaluación todavía no ocurre. | Espere a la fecha de la evaluación. |
| *El plazo para registrar notas de esta evaluación venció el …* | Pasaron más de 7 días. | Pida la corrección a la oficina académica. |
| *Fuera de horario de clases…* | No hay una clase en curso. | Tome la asistencia durante la clase. |
| *La clase de esta fecha fue reprogramada al …* | La clase se movió. | Tome la asistencia en la nueva fecha. |
| *Ya hay una solicitud pendiente para esa clase / evaluación.* | Ya pidió ese cambio. | Espere la respuesta del administrador. |
| *La nueva fecha no puede ser anterior a hoy.* / *…debe estar dentro del periodo académico* | La fecha propuesta no es válida. | Elija una fecha futura dentro del periodo. |
| *Ya hay otro periodo en curso. Ciérralo antes de iniciar este.* | Solo puede haber un periodo en curso. | Cierre primero el periodo actual. |
| *Debe quedar al menos un administrador activo.* | La acción dejaría el sistema sin administradores. | Asigne el rol a otra persona antes. |
| *La contraseña debe combinar letras y números.* | La contraseña no cumple el formato. | Use 8 o más caracteres con letras y números. |

## E. Estados que verá en el sistema

| Elemento | Estados |
|---|---|
| Periodo académico | PLANIFICADO · EN CURSO · CERRADO |
| Matrícula | REGISTRADA · CONFIRMADA · ANULADA |
| Curso inscrito | INSCRITO · RETIRADO |
| Sección | BORRADOR · ABIERTA · CERRADA · CANCELADA |
| Sesión de asistencia | ABIERTA · CERRADA |
| Plan de estudios | BORRADOR · VIGENTE · INACTIVO |
| Estudiante | ACTIVO · INACTIVO · EGRESADO · RETIRADO |
| Docente, curso y usuario | ACTIVO · INACTIVO |
| Solicitud de reprogramación | PENDIENTE · APROBADA · RECHAZADA |
| Curso en el historial | En curso · Aprobado · Desaprobado |

## F. Glosario

| Término | Definición |
|---|---|
| **Periodo académico** | Ciclo de estudios (por ejemplo `2026-2`) con fechas de clases y de matrícula. |
| **Ventana de matrícula** | Fechas en que se puede matricular e inscribir cursos. |
| **Plan de estudios** | Conjunto de cursos de una carrera, organizado por ciclos. |
| **Malla curricular** | Vista del plan de estudios con créditos, horas y prerrequisitos de cada curso. |
| **Ciclo** | Nivel del plan en el que se ubica un curso (1, 2, 3…). |
| **Prerrequisito** | Curso que se debe aprobar antes de llevar otro. |
| **Curso** | Asignatura del catálogo (por ejemplo, *Matemática 1*). |
| **Sección** | Grupo concreto de un curso en un periodo, con docente, horario, aula y cupo (por ejemplo `ISI101-A`). |
| **Cupo** | Cantidad máxima de alumnos de una sección. |
| **Matrícula** | Registro de un estudiante en un periodo. |
| **Inscripción** | Cada curso (sección) que el estudiante lleva dentro de su matrícula. |
| **Retiro** | Baja de un curso inscrito; el curso queda como RETIRADO. |
| **Esquema de evaluación** | Lista de evaluaciones de un curso en un periodo, con su peso, semana y sesión. |
| **Peso** | Porcentaje con el que una evaluación cuenta en el promedio. |
| **Sesión (de la semana)** | Número de clase dentro de la semana (1.ª o 2.ª) en que se toma una evaluación. |
| **Sesión de asistencia** | Registro de asistencia de una clase concreta. |
| **Plazo de notas** | 7 días desde la fecha de la evaluación para registrar la nota. |
| **Reprogramación** | Cambio de fecha de una clase o evaluación, solicitado por el docente y aprobado por el administrador. |
| **Ponderado** | Promedio de las notas finales de los cursos ponderado por sus créditos. |
| **Riesgo académico** | Nivel (alto, medio, bajo) que indica la probabilidad de que un estudiante tenga dificultades. |
| **Auditoría** | Registro de quién cambió una nota, cuándo y por qué. |
| **Rol activo** | Perfil (Administrador o Docente) con el que se está trabajando en la sesión. |

## G. Preguntas frecuentes

**Olvidé mi contraseña, ¿qué hago?**
Pida a un administrador que la restablezca desde **Usuarios → ⋯ → Restablecer contraseña**. Luego cámbiela en **Mi cuenta**.

**Tengo los dos roles. ¿Cómo paso de administrador a docente?**
Use **Cambiar rol** en la parte inferior del menú y elija el otro rol. No necesita cerrar sesión.

**¿Por qué no puedo eliminar un estudiante, docente o usuario?**
Para no perder el historial (matrículas, notas, auditorías), estos registros se **desactivan** en lugar de eliminarse.

**Me equivoqué en una nota y el plazo ya venció.**
Pida la corrección a la oficina académica. El administrador la corrige desde **Secciones → Notas** indicando el motivo.

**¿Por qué no aparece el botón para tomar asistencia?**
La asistencia solo se habilita durante el horario de la clase. Si la clase fue reprogramada, se habilita en la nueva fecha y hora.

**¿Puedo cambiar el horario de mi sección?**
No. Los horarios son fijos. Para mover una clase puntual, envíe una solicitud desde **Reprogramaciones**.

**Un estudiante no puede inscribirse en un curso. ¿Por qué?**
Revise el mensaje: puede faltarle un prerrequisito, la sección puede estar llena, puede cruzarse con otro curso o la matrícula puede estar fuera de plazo (ver el [Anexo D](#d-mensajes-frecuentes-y-qué-hacer)).

**¿Qué pasa con el pago cuando un estudiante retira un curso?**
El curso retirado **conserva su cobro**. La devolución o exoneración se gestiona fuera del sistema, según el reglamento de la institución.

**¿Por qué un alumno aparece en riesgo si tiene buen promedio en mi curso?**
El nivel considera **todos** sus cursos del periodo y los desaprobados anteriores que aún no aprueba. Revise la columna **Motivos**.

---

*Khipu — Gestor universitario. Para soporte, comuníquese con la oficina académica.*
