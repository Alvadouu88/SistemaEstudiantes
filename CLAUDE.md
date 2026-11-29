# SistemaEstudiantes — Guía de estructura y estilo

Sistema de seguimiento académico (estudiantes, docentes, cursos, secciones, asistencia, calificaciones).
Todo el código, nombres, mensajes y comentarios van **en español**.

## Stack

- Java 17, Spring Boot 4.1 (`spring-boot-starter-webmvc`, `data-jpa`, `security`, `validation`, `thymeleaf`)
- Thymeleaf + `thymeleaf-extras-springsecurity6`, Bootstrap **5.3.3** por CDN (jsdelivr)
- PostgreSQL, BD `GestorEstudiantes`; `spring.jpa.hibernate.ddl-auto=none` → **el esquema lo manejan los scripts de `base de datos/`**: `basededatosuniversidad.sql` (esquema completo, sin datos) y `datos_completos.sql` (todos los datos de prueba); ver su `LEEME.md`, las entidades deben mapear exactamente tablas/columnas existentes.
- Credenciales en `.env` (no se sube a git): `URL_DB`, `DB_USER`, `DB_PASSWORD`, `BOOT_USER`, `BOOT_PASSWORD`, importado con `spring.config.import=optional:file:.env[.properties]`.
- Lombok
- Paquete raíz: `com.marcos.sistemaestudiantes`

## Estructura de paquetes

```
config/      SecurityConfig, InitialDataConfig (CommandLineRunner que crea el admin)
controller/  @Controller MVC que devuelven vistas Thymeleaf
controller/api/  @RestController de la API REST (/api/**) + ApiExceptionHandler
dto/         <Entidad>RequestDto / <Entidad>ResponseDto (+ DTOs de reporte)
model/       Entidades JPA
repository/  Interfaces JpaRepository
service/     Lógica de negocio
resources/templates/<modulo>/<modulo>.html
resources/static/css/<modulo>.css, static/js/<modulo>.js, static/images/
```

## Patrón de un módulo CRUD (referencia: Curso, Docente, Estudiante)

Para un módulo nuevo, copiar la forma de `Curso*`:

### Entidad (`model/Curso.java`)
```java
@Entity
@Table(name = "curso")            // snake_case, singular
@Getter @Setter @NoArgsConstructor @AllArgsConstructor @Builder   // (una anotación por línea)
public class Curso {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_curso")    // PK siempre id_<tabla>, campo Java "id"
    private Long id;

    @Column(name = "codigo", nullable = false, length = 30, unique = true)
    private String codigo;

    @Column(name = "activo", nullable = false)
    @Builder.Default
    private Boolean activo = true; // defaults con @Builder.Default
}
```
- Siempre `@Column(name = ...)` explícito con `nullable`/`length`.
- FKs: `@ManyToOne(fetch = FetchType.LAZY)` + `@JoinColumn(name = "id_<tabla>", nullable = false)`.
- Unicidad compuesta en `@Table(uniqueConstraints = @UniqueConstraint(columnNames = {...}))`.
- Estados como `String` en MAYÚSCULAS (`"ACTIVO"`, `"BORRADOR"`, `"INSCRITO"`, `"CERRADA"`, `"OBLIGATORIO"`), o `Boolean activo`.
- Tipos: `Long` ids, `BigDecimal` notas/pesos, `LocalDate` / `OffsetDateTime` fechas, `Short` para cupos.

### DTOs (`dto/`)
- `record` de Java. Request con Bean Validation y mensajes en español terminados en punto:
  ```java
  @NotBlank(message = "El código es obligatorio.")
  @Size(max = 30, message = "El código no debe superar los 30 caracteres.")
  String codigo,
  @Pattern(regexp = "OBLIGATORIO|ELECTIVO", message = "El tipo debe ser OBLIGATORIO o ELECTIVO.")
  String tipo,
  Boolean activo
  ```
- Response: `record` plano con los campos a mostrar (incluye `id`).
- Los límites de `@Size` coinciden con el `length` de la entidad.

### Repository
```java
@Repository
public interface CursoRepository extends JpaRepository<Curso, Long> {
    boolean existsByCodigoIgnoreCase(String codigo);
    boolean existsByCodigoIgnoreCaseAndIdNot(String codigo, Long id);
    List<Curso> findByActivoTrue();
}
```
Preferir métodos derivados (`findBySeccion_IdAndEstado`); `@Query` JPQL con `@Param` cuando haga falta.

### Service
- `@Service` + `@Transactional(readOnly = true)` a nivel de clase; `@Transactional` en métodos que escriben.
- Inyección por constructor con campo `private final` (constructor explícito o `@RequiredArgsConstructor`).
- Nombres de métodos: `listarTodosPaginado(page, size)`, `listarActivos()`, `buscarPorId(id)`, `crear(dto)`, `actualizar(id, dto)`, `cambiarEstado(id, ...)`, `eliminar(id)`.
- Paginación: `PageRequest.of(page, size, Sort.by("id").descending())` y `.map(this::toResponseDto)`.
- Errores de negocio: `throw new IllegalArgumentException("Ya existe un curso registrado con el código: " + codigo)`.
- Helpers privados al final, bajo `// Métodos auxiliares privados`: `obtenerPorId`, `normalizarTexto` (trim + `toUpperCase(Locale.ROOT)` para códigos), `limpiarCampoOpcional` (blank → null), `toResponseDto`.
- Crear con `Entidad.builder()...build()`; actualizar con setters.

### Controller (MVC + Thymeleaf)
- `@Controller` + `@RequestMapping("/cursos")` (plural, minúsculas).
- Rutas: `GET /` listar (`page`, `size` default 0/10), `POST /guardar` (crear si `id == null`, si no actualizar), `POST /{id}/desactivar`, `POST /{id}/eliminar`.
- `@Valid @ModelAttribute("curso") CursoRequestDto dto, BindingResult bindingResult`; si hay errores o `IllegalArgumentException` se re-renderiza la vista con `abrirModal = true`.
- Mensajes flash: `redirectAttributes.addFlashAttribute("exito" | "error", "...")`, luego `redirect:/cursos?page=..&size=..`.
- Método privado `cargarVistaPaginada(model, dto, id, abrirModal, page, size)` que agrega `pagina`, `<plural>`, `<singular>`, `<singular>Id`, `abrirModal` y devuelve `"cursos/cursos"`.
- Controller llama al Service, no a repositorios directamente (`SeccionDocenteController` todavía usa repositorios: no es el modelo a seguir).

## API REST (`controller/api/`)

- `@RestController` + `@RequestMapping("/api/<plural>")`, nombre `<Entidad>ApiController`; `@Tag` y `@Operation(summary = "...")` en español (Swagger UI en `/swagger-ui.html`, solo escanea `controller/api`).
- Reutilizan los mismos services y DTOs `record` que las pantallas; nunca devuelven entidades JPA. Listas paginadas con `PaginaDto.de(page)`.
- CRUD: `GET` (page, size, q) / `GET /{id}` / `POST` (201 + Location) / `PUT /{id}` / `PATCH /{id}/estado` / `DELETE /{id}` (204). Cuerpos con `@Valid @RequestBody`.
- Errores en JSON (`ErrorApiDto`) desde `ApiExceptionHandler`: validación → 400 con `errores` por campo; `IllegalArgumentException` "No se encontró…" → 404, "Ya existe…" → 409, resto → 400; errores de la BD vía `MensajeErrorBd`.
- Seguridad (`apiSecurityFilterChain`, `@Order(1)`): HTTP Basic, sin sesión ni CSRF. `/api/docente/**` → DOCENTE (validar que la sección sea suya, si no `AccessDeniedException` → 403), `/api/yo` → autenticado, el resto de `/api/**` → ADMINISTRADOR.

## Base de datos y reglas de negocio

- En `base de datos/` solo hay dos `.sql`: los cambios de esquema se hacen en `basededatosuniversidad.sql` y los de datos en `datos_completos.sql` (fase de desarrollo: se reconstruye la BD con ambos, sacando antes un `pg_dump`). No se crean scripts de migración aparte.
- Las reglas de integridad viven en la BD como triggers/constraints (estilo del script: `fn_validar_…` + `trg_validar_…`, mensajes con `RAISE EXCEPTION` en español). Java las muestra traduciendo el error:
  ```java
  try {
      repository.saveAndFlush(entidad);           // flush dentro del try para capturar el trigger
  } catch (DataAccessException e) {
      throw MensajeErrorBd.comoExcepcion(e);      // -> IllegalArgumentException con el mensaje de la BD
  }
  ```
- Vistas de la BD se mapean como `@Entity @Immutable` de solo lectura (ej. `EvaluacionSeccionVista` → `v_evaluacion_seccion`).
- Funciones SQL se llaman con `@Query(value = "SELECT fn_…(:p)", nativeQuery = true)` y `@Transactional` en el método del repositorio.
- Reportes de varias tablas (dashboard) van en un `@Repository` con `JdbcTemplate` y records (`DashboardRepository`), no en entidades.
- El docente no reprograma directamente: crea una `SolicitudReprogramacion` (clase o evaluación) desde `/mis-solicitudes` (eligiendo el curso; para una clase solo pide la hora de inicio, el fin se calcula con la duración del horario) y el admin la aprueba en `/solicitudes`. El calendario real de clases (horarios + clases movidas) lo calcula `ClaseService` (`clasesEntre`); el calendario semanal del docente (`/mi-calendario`, 08:00–24:00) lo arma `CalendarioDocenteService`.
- Matrículas (`/matriculas`, `MatriculaService`): lista por periodo → detalle `/matriculas/{id}` donde se inscriben/retiran secciones. Estados `REGISTRADA` → `CONFIRMADA` (con ≥1 curso) o `ANULADA` (sin cursos); el periodo es `PLANIFICADO` → `EN_CURSO` → `CERRADO` (migración 03 quitó `MATRICULA` y la matrícula `CERRADA`); como solo hay una matrícula por estudiante y periodo (`uq_matricula`), volver a matricular reactiva la anulada. Ventana: matricular e inscribir solo entre `inicio_matricula` y `fin_matricula` (la BD valida la matrícula; la inscripción, `MatriculaService`); retirar hasta que cierre el periodo. Cerrar un periodo cierra sus secciones (`trg_cerrar_periodo`, migración 04). Si el estudiante no tiene plan activo, al matricularlo se le crea su `estudiante_plan` en un plan `VIGENTE`. Un curso retirado se reinscribe reactivando su `detalle_matricula` (unique matrícula + sección). Cupo, cruces, curso repetido y prerrequisitos los valida `fn_validar_inscripcion`.
- Seguimiento académico (`SeguimientoService` + `SeguimientoRepository` con JdbcTemplate): **único cálculo de riesgo** (lo usan `/seguimiento`, `/mi-seguimiento`, el dashboard y `/api/seguimiento`). Puntaje por curso del periodo (promedio < 11 o curso desaprobado +3, promedio < 14 +2, asistencia < 70 % +3, < 85 % +1, 2.ª vez o más +1) y +2 por cada desaprobado anterior aún no aprobado (máx. 3). Nivel ALTO ≥ 6, MEDIO 3–5, BAJO 1–2. Nota aprobatoria 14 (`SeguimientoService.NOTA_APROBATORIA`). Pruebas en `SeguimientoServiceTest`.
- Datos de prueba (`datos_completos.sql`): usuarios `cmendoza` y uno por docente con contraseña `123456`; 2027-1 tiene casos de cupo (ISI101-A), cruce (ISI102-A) y prerrequisito (ISI110-A).
- Reglas actuales: evaluaciones por curso y periodo (solo editables con el periodo `PLANIFICADO`) (`evaluacion_curso`, semana 1–18, sesión 1–2) replicadas en cada sección; horarios inmutables; cupo, cruces y prerrequisitos al matricular; plazo de notas de 7 días (admin con motivo, auditado); promedio sin redondear parciales.

## Seguridad y roles

- Roles `ADMINISTRADOR` y `DOCENTE` (`hasRole(...)`). Tras login → `/seleccionar-rol` → rol en sesión `rolActivo` → `/inicio` (o `inicio-docente`).
- Admin: `/cursos/**`, `/estudiantes/**`, `/docentes/**`, `/dashboard/**`, `/historial/**`, `/matriculas/**`, `/malla/**`, `/periodos/**`, `/secciones/**`, `/solicitudes/**`, `/usuarios/**`, `/seguimiento/**` (las evaluaciones están en `/cursos/{id}/evaluaciones` y el historial en `/historial/{idEstudiante}`). Docente: `/mis-secciones/**`, `/mis-solicitudes/**` (Reprogramaciones), `/mi-calendario/**`, `/mi-seguimiento/**`, `/calificaciones/**`, `/asistencia/**`.
- Cualquier usuario autenticado: `/mi-cuenta` (sus datos y cambio de contraseña; usa el sidebar del `rolActivo`).
- Usuarios (`/usuarios`, `UsuarioService`): solo roles `ADMINISTRADOR` y `DOCENTE` (migración 05 quitó `ACADEMICO`); el rol `DOCENTE` exige docente vinculado y viceversa (la BD también lo valida). `nombre_usuario` en minúsculas (el login lo normaliza). Contraseña de 8–72 caracteres con letras y números. No se eliminan: se desactivan; nadie se desactiva ni se quita `ADMINISTRADOR` a sí mismo y siempre queda un administrador activo. Al editar, el orden de guardado (vincular docente → roles → desvincular) respeta los triggers de `usuario_rol`. Desde Docentes, "Crear usuario" abre `/usuarios?docente={id}`.
- **Al crear una ruta nueva, agregarla en `SecurityConfig`.**
- En rutas de docente validar que la sección pertenezca al docente logueado (`seccion.getDocente().getId().equals(usuario.getDocente().getId())`), si no `redirect:/inicio?error=acceso_denegado`.
- Formularios POST incluyen el token CSRF:
  `<input type="hidden" th:if="${_csrf != null}" th:name="${_csrf.parameterName}" th:value="${_csrf.token}">`

## Frontend

### Paleta (variables CSS en español — usar SIEMPRE estas)
```css
:root {
    --azul-principal: #1E3A8A;   /* barra superior, títulos, botón principal */
    --azul-claro:     #2563EB;   /* acentos, focus, enlaces */
    --azul-hover:     #172554;   /* hover de botones, h1 */
    --verde:          #16A34A;   /* activo / éxito */
    --amarillo:       #F59E0B;   /* advertencia / tipo */
    --rojo:           #DC2626;   /* desactivar / error */
    --fondo:          #F8FAFC;
    --blanco:         #FFFFFF;
    --texto:          #0F172A;
    --texto-suave:    #566579;   /* 5.4:1 o más sobre blanco, fondo y gris claro */
    --borde:          #E2E8F0;
}
```
Tonos de apoyo (Tailwind slate/blue): `#EFF6FF`, `#BFDBFE`, `#DBEAFE`, `#1D4ED8` (azules suaves), `#DCFCE7`/`#15803D` (pill activo), `#FEF2F2`/`#FECACA` (rojo suave), `#F1F5F9`/`#CBD5E1` (gris).
Nota: `login.css` y `dashboard.css` usan nombres en inglés (`--primary`, `--text-primary`…) con los mismos valores; en código nuevo usar los nombres en español.

### Sidebar del administrador
- Toda pantalla de admin usa el fragmento `templates/fragments/sidebar.html` en lugar de una barra superior:
  ```html
  <link rel="stylesheet" th:href="@{/css/sidebar.css}">   <!-- en <head>, después de main.css -->
  <body class="con-sidebar">
  <aside th:replace="~{fragments/sidebar :: sidebar('cursos')}"></aside>  <!-- parámetro = enlace activo -->
  ```
- Al crear una pantalla de admin nueva, agregar su enlace en el fragmento (grupos Gestión / Académico / Reportes) con un ícono de Bootstrap Icons (`<i class="bi bi-…"></i><span>Texto</span>`).
- Es retráctil: el botón ☰ agrega `sidebar-mini` al `<body>` (solo íconos) y la preferencia se guarda en `localStorage`.
- Las pantallas que dependen de una entidad no van al sidebar: se abren con un botón en su lista (ej. Cursos → Evaluaciones, Estudiantes → Ver historial).
- Las pantallas del docente usan el mismo diseño: `fragments/sidebar :: sidebarDocente('asistencia', ${seccion})` (con `seccion = null` fuera de una sección) y cargan además `/css/docente.css`.
- Listas que se eligen antes del detalle se muestran como tarjetas (`grid-tarjetas` + `tarjeta-seleccion`), con filtro en el navegador usando `/js/filtro-tarjetas.js` (`data-filtro-texto`, `data-filtro-campo`, `data-buscar`). Ej.: Secciones → cursos, Malla → planes.

### Hojas de estilo por tipo de pantalla
- **Pantallas CRUD de admin** (cursos, docentes, estudiantes): Bootstrap 5.3.3 + `/css/main.css` + `/css/sidebar.css`. Layout: sidebar → `main.contenedor-principal` → `section.encabezado-pagina` (h1 + p + botón `btn btn-agregar`) → alertas `exito`/`error` → `section.tarjeta-tabla` con `tarjeta-tabla__cabecera` (título, conteo y buscador `form.buscador-tabla` con parámetro `q`), tabla `table tabla-responsiva align-middle mb-0` (cada `<td>` con `data-label`, en móvil se apila como tarjeta), paginación Bootstrap que conserva `q` y `estado-vacio` (uno sin datos y otro sin resultados) → modal de formulario + modal `confirmacionModal` + `form#formAccion` oculto.
- **Acciones de fila**: botón `btn-editar` visible + menú `⋯` (`dropdown` con `btn-mas`, `menu-acciones` y `data-bs-popper-config='{"strategy":"fixed"}'`) para las demás acciones; `Desactivar` va en el menú como `dropdown-item btn-desactivar`.
- **Errores**: `templates/error.html` (404/403/500) sin sidebar; `/error` es público en `SecurityConfig`.
- **Panel de docente / sección**: `/css/seccion.css` o `/css/inicio-docente.css` (sin Bootstrap), layout con `aside.sidebar` + `main.main-content`, navegación `sidebar-nav` con clase `activo` en el ítem actual.
- **Login / selección de rol**: `/css/login.css`.

### Convención de clases CSS
- Nombres en español, kebab-case, estilo BEM ligero: `tarjeta-tabla`, `tarjeta-tabla__cabecera`, `etiqueta-estado--activo`.
- Botones: `btn-agregar` (primario), `btn-cancelar`, `btn-editar`, `btn-desactivar`.
- Pills: `etiqueta-estado`, `etiqueta-tipo`. Códigos monoespaciados: `codigo-curso`, `codigo-docente`, `codigo-estudiante`.
- Bordes redondeados 6–14px, sombras suaves, transiciones `0.2s ease`. Evitar estilos inline.

### Plantillas Thymeleaf
- `<html lang="es" xmlns:th="http://www.thymeleaf.org">`, título `"<Pantalla> | Khipu"` (Khipu es el nombre del sistema en logo, títulos y textos).
- Recursos con `th:href="@{/css/...}"`, `th:src="@{/js/...}"`; enlaces con `@{/ruta/{id}(id=${...})}`.
- Formulario con `th:object`, `th:field="*{campo}"` y errores `th:classappend="${#fields.hasErrors('campo')} ? 'is-invalid'"` + `<div class="invalid-feedback" th:errors="*{campo}">`.
- Datos para editar se pasan al JS vía `th:attr="data-id=${item.id},data-nombre=${item.nombre},..."`.
- `<body th:attr="data-abrir-modal=${abrirModal}">` para reabrir el modal tras error de validación.

### JavaScript (`static/js/<modulo>.js`)
- Vanilla JS dentro de `document.addEventListener("DOMContentLoaded", () => { ... })`.
- `const`, funciones flecha, `getElementById`, template literals, comentarios en español.
- Modales con `new bootstrap.Modal(...)`; helper `mostrarConfirmacion(titulo, mensaje, textoBoton, claseBoton, accion)` antes de cada submit/desactivar.
- Acciones POST: `formAccion.action = \`${formAccion.dataset.baseUrl}${id}/desactivar\`; formAccion.submit();`
- Textos con comillas tipográficas: `“${nombre}”`.

## Convenciones generales de código

- Indentación 4 espacios, llaves en la misma línea.
- Clases en PascalCase (`HistorialAcademicoController`, `AsistenciaService`); métodos/variables camelCase en español (`listarActivos`, `codigoNormalizado`).
- Comentarios en español; bloques grandes separados con `// ====...` y títulos numerados (ver `SeccionDocenteController`).
- Imports explícitos (evitar `java.util.Map` con nombre completo en el cuerpo).

## Inconsistencias conocidas (no replicar)

- `SeccionDocenteController` todavía accede a repositorios para alumnos y asistencia (calificaciones y evaluaciones ya usan services).
- El historial académico se calcula desde `Calificacion` (no existe tabla `historial_academico`).
- Los DTOs son siempre `record`; los de reportes se llaman `<Entidad>ReporteDto` (no `RequestDto`).

## Ejecutar

```
./mvnw spring-boot:run
```
Requiere PostgreSQL local con la BD creada según `base de datos/LEEME.md` y el archivo `.env`. Admin inicial desde `BOOT_USER`/`BOOT_PASSWORD`.
