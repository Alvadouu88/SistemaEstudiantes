# SistemaEstudiantes — Guía de estructura y estilo

Sistema de seguimiento académico (estudiantes, docentes, cursos, secciones, asistencia, calificaciones).
Todo el código, nombres, mensajes y comentarios van **en español**.

## Stack

- Java 17, Spring Boot 4.1 (`spring-boot-starter-webmvc`, `data-jpa`, `security`, `validation`, `thymeleaf`)
- Thymeleaf + `thymeleaf-extras-springsecurity6`, Bootstrap **5.3.3** por CDN (jsdelivr)
- PostgreSQL, BD `seguimiento_academico`; `spring.jpa.hibernate.ddl-auto=none` → **el esquema lo maneja la BD**, las entidades deben mapear exactamente tablas/columnas existentes.
- Lombok
- Paquete raíz: `com.marcos.sistemaestudiantes`

## Estructura de paquetes

```
config/      SecurityConfig, InitialDataConfig (CommandLineRunner que crea el admin)
controller/  @Controller MVC que devuelven vistas Thymeleaf (no REST)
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

## Seguridad y roles

- Roles `ADMINISTRADOR` y `DOCENTE` (`hasRole(...)`). Tras login → `/seleccionar-rol` → rol en sesión `rolActivo` → `/inicio` (o `inicio-docente`).
- Admin: `/cursos/**`, `/estudiantes/**`, `/docentes/**`, `/dashboard/**`, `/historial/**`, `/matriculas/**`. Docente: `/mis-secciones/**`, `/calificaciones/**`, `/asistencia/**`.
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
    --texto-suave:    #64748B;
    --borde:          #E2E8F0;
}
```
Tonos de apoyo (Tailwind slate/blue): `#EFF6FF`, `#BFDBFE`, `#DBEAFE`, `#1D4ED8` (azules suaves), `#DCFCE7`/`#15803D` (pill activo), `#FEF2F2`/`#FECACA` (rojo suave), `#F1F5F9`/`#CBD5E1` (gris).
Nota: `login.css`, `dashboard.css` y `docentes.css` usan nombres en inglés (`--primary`, `--text-primary`…) con los mismos valores; en código nuevo usar los nombres en español.

### Hojas de estilo por tipo de pantalla
- **Pantallas CRUD de admin** (cursos, docentes, estudiantes): Bootstrap 5.3.3 + `/css/main.css`. Layout: `header.barra-superior` (logo `logo2.png` + "Volver al inicio") → `main.contenedor-principal` → `section.encabezado-pagina` (h1 + p + botón `btn btn-agregar`) → alertas `exito`/`error` → `section.tarjeta-tabla` con `tarjeta-tabla__cabecera`, tabla `table align-middle mb-0`, paginación Bootstrap y `estado-vacio` → modal de formulario + modal `confirmacionModal` + `form#formAccion` oculto.
- **Panel de docente / sección**: `/css/seccion.css` o `/css/inicio-docente.css` (sin Bootstrap), layout con `aside.sidebar` + `main.main-content`, navegación `sidebar-nav` con clase `activo` en el ítem actual.
- **Login / selección de rol**: `/css/login.css`.

### Convención de clases CSS
- Nombres en español, kebab-case, estilo BEM ligero: `tarjeta-tabla`, `tarjeta-tabla__cabecera`, `etiqueta-estado--activo`.
- Botones: `btn-agregar` (primario), `btn-cancelar`, `btn-editar`, `btn-desactivar`.
- Pills: `etiqueta-estado`, `etiqueta-tipo`. Códigos monoespaciados: `codigo-curso`, `codigo-docente`, `codigo-estudiante`.
- Bordes redondeados 6–14px, sombras suaves, transiciones `0.2s ease`. Evitar estilos inline.

### Plantillas Thymeleaf
- `<html lang="es" xmlns:th="http://www.thymeleaf.org">`, título `"<Pantalla> | Sistema Estudiantes"`.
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

- `SeccionDocenteController` accede directo a los repositorios; la lógica debería pasar a services.
- El historial académico se calcula desde `Calificacion` (no existe tabla `historial_academico`).
- Los DTOs son siempre `record`; los de reportes se llaman `<Entidad>ReporteDto` (no `RequestDto`).

## Ejecutar

```
./mvnw spring-boot:run
```
Requiere PostgreSQL local con la BD `seguimiento_academico` (ver `application.properties`). Admin inicial desde `app.bootstrap.admin.*`.
