package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.EstudianteOpcionDto;
import com.marcos.sistemaestudiantes.dto.InscripcionRequestDto;
import com.marcos.sistemaestudiantes.dto.MatriculaDetalleDto;
import com.marcos.sistemaestudiantes.dto.MatriculaRequestDto;
import com.marcos.sistemaestudiantes.dto.MatriculaResumenDto;
import com.marcos.sistemaestudiantes.dto.SeccionDisponibleDto;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.MatriculaService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.net.URI;
import java.util.List;

/**
 * API REST de matrículas (solo administrador). Cupo, cruces de horario, curso repetido
 * y prerrequisitos los valida la BD al inscribir.
 */
@RestController
@RequestMapping("/api/matriculas")
@Tag(name = "Matrículas", description = "Matricular estudiantes e inscribir o retirar cursos")
public class MatriculaApiController {

    private final MatriculaService matriculaService;
    private final EvaluacionCursoService evaluacionCursoService;
    private final UsuarioSecurityService usuarioService;

    public MatriculaApiController(MatriculaService matriculaService,
                                  EvaluacionCursoService evaluacionCursoService,
                                  UsuarioSecurityService usuarioService) {
        this.matriculaService = matriculaService;
        this.evaluacionCursoService = evaluacionCursoService;
        this.usuarioService = usuarioService;
    }

    @GetMapping
    @Operation(summary = "Matrículas de un periodo (por defecto, el periodo en curso) con búsqueda por estudiante")
    public List<MatriculaResumenDto> listar(
            @RequestParam(name = "periodo", required = false) Long idPeriodo,
            @RequestParam(name = "q", required = false) String busqueda) {
        return matriculaService.listarPorPeriodo(periodo(idPeriodo), busqueda);
    }

    @GetMapping("/estudiantes-disponibles")
    @Operation(summary = "Estudiantes activos con plan activo que aún no tienen matrícula en el periodo")
    public List<EstudianteOpcionDto> listarEstudiantesDisponibles(@RequestParam(name = "periodo", required = false) Long idPeriodo) {
        return matriculaService.listarEstudiantesSinMatricula(periodo(idPeriodo));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Matrícula con sus cursos inscritos y retirados")
    public MatriculaDetalleDto buscarPorId(@PathVariable Long id) {
        return matriculaService.obtenerDetalle(id);
    }

    @GetMapping("/{id}/secciones-disponibles")
    @Operation(summary = "Secciones abiertas del plan del estudiante en las que se puede inscribir")
    public List<SeccionDisponibleDto> listarSeccionesDisponibles(@PathVariable Long id) {
        return matriculaService.listarSeccionesDisponibles(id);
    }

    @PostMapping
    @Operation(summary = "Registrar una matrícula (estado REGISTRADA)")
    public ResponseEntity<MatriculaDetalleDto> crear(@Valid @RequestBody MatriculaRequestDto dto, Authentication authentication) {
        Long id = matriculaService.crear(dto, usuarioService.obtenerUsuario(authentication.getName()));
        URI ubicacion = ServletUriComponentsBuilder.fromCurrentRequest().path("/{id}").buildAndExpand(id).toUri();
        return ResponseEntity.created(ubicacion).body(matriculaService.obtenerDetalle(id));
    }

    @PostMapping("/{id}/inscripciones")
    @Operation(summary = "Inscribir en una sección (valida cupo, cruces y prerrequisitos)")
    public MatriculaDetalleDto inscribir(@PathVariable Long id, @Valid @RequestBody InscripcionRequestDto dto) {
        matriculaService.inscribir(id, dto.idSeccion());
        return matriculaService.obtenerDetalle(id);
    }

    @PostMapping("/{id}/inscripciones/{idDetalle}/retirar")
    @Operation(summary = "Retirar un curso inscrito (conserva el cobro)")
    public MatriculaDetalleDto retirar(@PathVariable Long id, @PathVariable Long idDetalle) {
        matriculaService.retirar(id, idDetalle);
        return matriculaService.obtenerDetalle(id);
    }

    @PostMapping("/{id}/confirmar")
    @Operation(summary = "Confirmar la matrícula (requiere al menos un curso inscrito)")
    public MatriculaDetalleDto confirmar(@PathVariable Long id) {
        matriculaService.confirmar(id);
        return matriculaService.obtenerDetalle(id);
    }

    @PostMapping("/{id}/anular")
    @Operation(summary = "Anular la matrícula (sin cursos inscritos)")
    public MatriculaDetalleDto anular(@PathVariable Long id) {
        matriculaService.anular(id);
        return matriculaService.obtenerDetalle(id);
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Eliminar una matrícula creada por error (registrada y sin ningún curso)")
    public ResponseEntity<Void> eliminar(@PathVariable Long id) {
        matriculaService.eliminar(id);
        return ResponseEntity.noContent().build();
    }

    // Método auxiliar privado
    private Long periodo(Long idPeriodo) {
        Long periodo = idPeriodo != null ? idPeriodo : evaluacionCursoService.periodoPorDefecto();
        if (periodo == null) {
            throw new IllegalArgumentException("No se encontró ningún periodo académico registrado.");
        }
        return periodo;
    }
}
