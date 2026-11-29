package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.CalendarioDiaDto;
import com.marcos.sistemaestudiantes.dto.ClaseProgramadaDto;
import com.marcos.sistemaestudiantes.dto.EvaluacionSeccionDto;
import com.marcos.sistemaestudiantes.dto.NotasAlumnoDto;
import com.marcos.sistemaestudiantes.dto.SeccionResumenDto;
import com.marcos.sistemaestudiantes.dto.SeguimientoEstudianteDto;
import com.marcos.sistemaestudiantes.dto.SolicitudClaseRequestDto;
import com.marcos.sistemaestudiantes.dto.SolicitudDto;
import com.marcos.sistemaestudiantes.dto.SolicitudEvaluacionRequestDto;
import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.service.CalendarioDocenteService;
import com.marcos.sistemaestudiantes.service.CalificacionService;
import com.marcos.sistemaestudiantes.service.ClaseService;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.EvaluacionService;
import com.marcos.sistemaestudiantes.service.SeccionService;
import com.marcos.sistemaestudiantes.service.SeguimientoService;
import com.marcos.sistemaestudiantes.service.SolicitudReprogramacionService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.util.List;

/**
 * API REST del docente: solo ve y actúa sobre sus propias secciones.
 */
@RestController
@RequestMapping("/api/docente")
@Tag(name = "Panel del docente", description = "Secciones, notas, calendario, seguimiento y reprogramaciones del docente autenticado")
public class PanelDocenteApiController {

    private final UsuarioSecurityService usuarioService;
    private final SeccionService seccionService;
    private final EvaluacionService evaluacionService;
    private final CalificacionService calificacionService;
    private final ClaseService claseService;
    private final CalendarioDocenteService calendarioService;
    private final SolicitudReprogramacionService solicitudService;
    private final SeguimientoService seguimientoService;
    private final EvaluacionCursoService evaluacionCursoService;

    public PanelDocenteApiController(UsuarioSecurityService usuarioService,
                                     SeccionService seccionService,
                                     EvaluacionService evaluacionService,
                                     CalificacionService calificacionService,
                                     ClaseService claseService,
                                     CalendarioDocenteService calendarioService,
                                     SolicitudReprogramacionService solicitudService,
                                     SeguimientoService seguimientoService,
                                     EvaluacionCursoService evaluacionCursoService) {
        this.usuarioService = usuarioService;
        this.seccionService = seccionService;
        this.evaluacionService = evaluacionService;
        this.calificacionService = calificacionService;
        this.claseService = claseService;
        this.calendarioService = calendarioService;
        this.solicitudService = solicitudService;
        this.seguimientoService = seguimientoService;
        this.evaluacionCursoService = evaluacionCursoService;
    }

    // ==========================================
    // 1. SECCIONES DEL DOCENTE
    // ==========================================
    @GetMapping("/secciones")
    @Operation(summary = "Mis secciones (abiertas y cerradas)")
    public List<SeccionResumenDto> listarSecciones(Authentication authentication) {
        return seccionService.listarResumenDelDocente(idDocente(usuario(authentication)));
    }

    @GetMapping("/secciones/{id}/evaluaciones")
    @Operation(summary = "Evaluaciones de una de mis secciones")
    public List<EvaluacionSeccionDto> listarEvaluaciones(@PathVariable Long id, Authentication authentication) {
        validarSeccion(id, usuario(authentication));
        return evaluacionService.listarPorSeccion(id);
    }

    @GetMapping("/secciones/{id}/notas")
    @Operation(summary = "Alumnos de una de mis secciones con sus notas")
    public List<NotasAlumnoDto> listarNotas(@PathVariable Long id, Authentication authentication) {
        validarSeccion(id, usuario(authentication));
        return calificacionService.listarNotasPorAlumno(id);
    }

    @GetMapping("/secciones/{id}/clases-reprogramables")
    @Operation(summary = "Próximas clases que puedo pedir reprogramar (idHorario y fecha para la solicitud)")
    public List<ClaseProgramadaDto> listarClasesReprogramables(@PathVariable Long id, Authentication authentication) {
        validarSeccion(id, usuario(authentication));
        return claseService.clasesReprogramables(id);
    }

    // ==========================================
    // 2. CALENDARIO SEMANAL
    // ==========================================
    @GetMapping("/calendario")
    @Operation(summary = "Mis clases de la semana que contiene la fecha (por defecto, la semana actual)")
    public List<CalendarioDiaDto> verCalendario(
            @RequestParam(name = "semana", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate semana,
            Authentication authentication) {
        return calendarioService.semana(idDocente(usuario(authentication)), calendarioService.inicioDeSemana(semana));
    }

    @GetMapping("/seguimiento")
    @Operation(summary = "Mis alumnos del periodo en curso con su nivel de riesgo académico")
    public List<SeguimientoEstudianteDto> verSeguimiento(Authentication authentication) {
        Long periodo = evaluacionCursoService.periodoPorDefecto();
        return periodo == null ? List.of() : seguimientoService.listarDelDocente(periodo, idDocente(usuario(authentication)));
    }

    // ==========================================
    // 3. SOLICITUDES DE REPROGRAMACIÓN
    // ==========================================
    @GetMapping("/solicitudes")
    @Operation(summary = "Mis solicitudes de reprogramación")
    public List<SolicitudDto> listarSolicitudes(Authentication authentication) {
        return solicitudService.listarDelUsuario(usuario(authentication).getId());
    }

    @PostMapping("/solicitudes/clase")
    @Operation(summary = "Pedir reprogramar una clase (solo hora de inicio; dura lo mismo que la original)")
    public ResponseEntity<Void> solicitarClase(@Valid @RequestBody SolicitudClaseRequestDto dto, Authentication authentication) {
        Usuario usuario = usuario(authentication);
        validarSeccion(dto.idSeccion(), usuario);
        solicitudService.solicitarClase(dto.idSeccion(), dto.idHorario(), dto.fechaOriginal(), dto.fechaNueva(),
                dto.horaInicio(), dto.motivo(), usuario);
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }

    @PostMapping("/solicitudes/evaluacion")
    @Operation(summary = "Pedir reprogramar una evaluación sin notas")
    public ResponseEntity<Void> solicitarEvaluacion(@Valid @RequestBody SolicitudEvaluacionRequestDto dto, Authentication authentication) {
        Usuario usuario = usuario(authentication);
        validarSeccion(dto.idSeccion(), usuario);
        solicitudService.solicitarEvaluacion(dto.idSeccion(), dto.idEvaluacion(), dto.fechaNueva(), dto.motivo(), usuario);
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }

    // Métodos auxiliares privados
    private Usuario usuario(Authentication authentication) {
        return usuarioService.obtenerUsuario(authentication.getName());
    }

    private Long idDocente(Usuario usuario) {
        if (usuario.getDocente() == null) {
            throw new AccessDeniedException("El usuario no está vinculado a un docente.");
        }
        return usuario.getDocente().getId();
    }

    // SEGURIDAD: la sección debe pertenecer al docente autenticado (si no, 403)
    private void validarSeccion(Long idSeccion, Usuario usuario) {
        Seccion seccion = seccionService.obtenerPorId(idSeccion);
        if (!seccion.getDocente().getId().equals(idDocente(usuario))) {
            throw new AccessDeniedException("La sección no pertenece al docente autenticado.");
        }
    }
}
