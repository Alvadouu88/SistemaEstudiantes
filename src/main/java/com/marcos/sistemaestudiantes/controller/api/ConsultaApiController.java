package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.CambioDocenteDto;
import com.marcos.sistemaestudiantes.dto.ClaseProgramadaDto;
import com.marcos.sistemaestudiantes.dto.DashboardDto;
import com.marcos.sistemaestudiantes.dto.EvaluacionSeccionDto;
import com.marcos.sistemaestudiantes.dto.MatriculaReporteDto;
import com.marcos.sistemaestudiantes.dto.NotasAlumnoDto;
import com.marcos.sistemaestudiantes.dto.PeriodoMatriculaDto;
import com.marcos.sistemaestudiantes.dto.PeriodoResponseDto;
import com.marcos.sistemaestudiantes.dto.PlanCursoResponseDto;
import com.marcos.sistemaestudiantes.dto.PlanResumenDto;
import com.marcos.sistemaestudiantes.dto.ResumenPeriodoDto;
import com.marcos.sistemaestudiantes.dto.SeccionResumenDto;
import com.marcos.sistemaestudiantes.service.CalificacionService;
import com.marcos.sistemaestudiantes.service.ClaseService;
import com.marcos.sistemaestudiantes.service.DashboardService;
import com.marcos.sistemaestudiantes.service.EstudianteService;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.EvaluacionService;
import com.marcos.sistemaestudiantes.service.HistorialAcademicoService;
import com.marcos.sistemaestudiantes.service.MallaService;
import com.marcos.sistemaestudiantes.service.MatriculaService;
import com.marcos.sistemaestudiantes.service.PeriodoAcademicoService;
import com.marcos.sistemaestudiantes.service.SeccionService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;

/**
 * API REST de consultas académicas del administrador: periodos, malla, secciones,
 * historial académico, matrículas, dashboard y estudiantes en riesgo.
 */
@RestController
@RequestMapping("/api")
@Tag(name = "Consultas académicas", description = "Periodos, malla, secciones, historial, matrículas, dashboard y riesgo académico")
public class ConsultaApiController {

    private final PeriodoAcademicoService periodoService;
    private final MallaService mallaService;
    private final SeccionService seccionService;
    private final EvaluacionService evaluacionService;
    private final EvaluacionCursoService evaluacionCursoService;
    private final ClaseService claseService;
    private final CalificacionService calificacionService;
    private final EstudianteService estudianteService;
    private final HistorialAcademicoService historialService;
    private final MatriculaService matriculaService;
    private final DashboardService dashboardService;

    public ConsultaApiController(PeriodoAcademicoService periodoService,
                                 MallaService mallaService,
                                 SeccionService seccionService,
                                 EvaluacionService evaluacionService,
                                 EvaluacionCursoService evaluacionCursoService,
                                 ClaseService claseService,
                                 CalificacionService calificacionService,
                                 EstudianteService estudianteService,
                                 HistorialAcademicoService historialService,
                                 MatriculaService matriculaService,
                                 DashboardService dashboardService) {
        this.periodoService = periodoService;
        this.mallaService = mallaService;
        this.seccionService = seccionService;
        this.evaluacionService = evaluacionService;
        this.evaluacionCursoService = evaluacionCursoService;
        this.claseService = claseService;
        this.calificacionService = calificacionService;
        this.estudianteService = estudianteService;
        this.historialService = historialService;
        this.matriculaService = matriculaService;
        this.dashboardService = dashboardService;
    }

    // ==========================================
    // 1. PERIODOS Y MALLA CURRICULAR
    // ==========================================
    @GetMapping("/periodos")
    @Operation(summary = "Listar periodos académicos")
    public List<PeriodoResponseDto> listarPeriodos() {
        return periodoService.listar();
    }

    @GetMapping("/planes")
    @Operation(summary = "Listar planes de estudio con su resumen")
    public List<PlanResumenDto> listarPlanes() {
        return mallaService.listarResumenPlanes();
    }

    @GetMapping("/planes/{idPlan}/cursos")
    @Operation(summary = "Cursos de la malla de un plan (créditos, horas, sesiones y prerrequisitos)")
    public List<PlanCursoResponseDto> listarCursosDelPlan(@PathVariable Long idPlan) {
        mallaService.obtenerPlan(idPlan);
        return mallaService.listarCursosDelPlan(idPlan);
    }

    // ==========================================
    // 2. SECCIONES
    // ==========================================
    @GetMapping("/secciones")
    @Operation(summary = "Secciones de un periodo (por defecto, el periodo en curso)")
    public List<SeccionResumenDto> listarSecciones(@RequestParam(name = "periodo", required = false) Long idPeriodo) {
        Long periodo = idPeriodo != null ? idPeriodo : evaluacionCursoService.periodoPorDefecto();
        return periodo == null ? List.of() : seccionService.listarPorPeriodo(periodo);
    }

    @GetMapping("/secciones/{id}/evaluaciones")
    @Operation(summary = "Evaluaciones de una sección con su fecha efectiva y plazo de notas")
    public List<EvaluacionSeccionDto> listarEvaluaciones(@PathVariable Long id) {
        seccionService.obtenerPorId(id);
        return evaluacionService.listarPorSeccion(id);
    }

    @GetMapping("/secciones/{id}/notas")
    @Operation(summary = "Alumnos inscritos en la sección y sus notas por evaluación")
    public List<NotasAlumnoDto> listarNotas(@PathVariable Long id) {
        seccionService.obtenerPorId(id);
        return calificacionService.listarNotasPorAlumno(id);
    }

    @GetMapping("/secciones/{id}/clases")
    @Operation(summary = "Clases de la sección entre dos fechas (incluye reprogramadas); por defecto, las próximas 2 semanas")
    public List<ClaseProgramadaDto> listarClases(
            @PathVariable Long id,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate desde,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate hasta) {
        LocalDate inicio = desde != null ? desde : LocalDate.now();
        LocalDate fin = hasta != null ? hasta : inicio.plusDays(13);
        validarRango(inicio, fin);
        return claseService.clasesEntre(id, inicio, fin);
    }

    @GetMapping("/secciones/{id}/docentes")
    @Operation(summary = "Historial de cambios de docente de la sección")
    public List<CambioDocenteDto> listarCambiosDocente(@PathVariable Long id) {
        seccionService.obtenerPorId(id);
        return seccionService.listarHistorialDocentes(id);
    }

    // ==========================================
    // 3. HISTORIAL ACADÉMICO Y MATRÍCULAS
    // ==========================================
    @GetMapping("/estudiantes/{id}/historial")
    @Operation(summary = "Periodos en los que el estudiante tiene matrícula")
    public List<PeriodoMatriculaDto> listarPeriodosDelEstudiante(@PathVariable Long id) {
        estudianteService.buscarPorId(id);
        return historialService.listarPeriodos(id);
    }

    @GetMapping("/estudiantes/{id}/historial/{idPeriodo}")
    @Operation(summary = "Historial del estudiante en un periodo: cursos, notas, promedios y asistencia")
    public ResumenPeriodoDto verHistorial(@PathVariable Long id, @PathVariable Long idPeriodo) {
        estudianteService.buscarPorId(id);
        return historialService.resumenPeriodo(id, idPeriodo);
    }

    @GetMapping("/matriculas")
    @Operation(summary = "Reporte de matrículas registradas")
    public List<MatriculaReporteDto> listarMatriculas() {
        return matriculaService.obtenerReporte();
    }

    // ==========================================
    // 4. DASHBOARD Y RIESGO ACADÉMICO
    // ==========================================
    @GetMapping("/dashboard")
    @Operation(summary = "Indicadores del periodo (por defecto, el periodo en curso)")
    public DashboardDto verDashboard(@RequestParam(name = "periodo", required = false) Long idPeriodo) {
        return dashboardService.obtener(periodoObligatorio(idPeriodo));
    }

    @GetMapping("/riesgo")
    @Operation(summary = "Estudiantes en riesgo académico del periodo (promedio bajo o asistencia baja)")
    public List<DashboardDto.AlumnoRiesgo> listarAlumnosEnRiesgo(@RequestParam(name = "periodo", required = false) Long idPeriodo) {
        return dashboardService.obtener(periodoObligatorio(idPeriodo)).alumnosRiesgo();
    }

    // Métodos auxiliares privados
    private Long periodoObligatorio(Long idPeriodo) {
        Long periodo = idPeriodo != null ? idPeriodo : evaluacionCursoService.periodoPorDefecto();
        if (periodo == null) {
            throw new IllegalArgumentException("No se encontró ningún periodo académico registrado.");
        }
        return periodo;
    }

    private void validarRango(LocalDate desde, LocalDate hasta) {
        if (hasta.isBefore(desde)) {
            throw new IllegalArgumentException("La fecha “hasta” no puede ser anterior a “desde”.");
        }
        if (desde.plusDays(186).isBefore(hasta)) {
            throw new IllegalArgumentException("El rango de fechas no puede superar los 6 meses.");
        }
    }
}
