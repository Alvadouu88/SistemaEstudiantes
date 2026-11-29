package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.SeguimientoEstudianteDto;
import com.marcos.sistemaestudiantes.dto.SeguimientoResumenDto;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.SeguimientoService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.Locale;

/**
 * API REST del seguimiento académico (solo administrador): nivel de riesgo de los estudiantes.
 */
@RestController
@RequestMapping("/api/seguimiento")
@Tag(name = "Seguimiento académico", description = "Estudiantes en riesgo por calificaciones, asistencia y cursos desaprobados")
public class SeguimientoApiController {

    private final SeguimientoService seguimientoService;
    private final EvaluacionCursoService evaluacionCursoService;

    public SeguimientoApiController(SeguimientoService seguimientoService,
                                    EvaluacionCursoService evaluacionCursoService) {
        this.seguimientoService = seguimientoService;
        this.evaluacionCursoService = evaluacionCursoService;
    }

    @GetMapping
    @Operation(summary = "Resumen del periodo (por defecto, el en curso): estudiantes por nivel y detalle; filtro opcional por nivel")
    public SeguimientoResumenDto verResumen(@RequestParam(name = "periodo", required = false) Long idPeriodo,
                                            @RequestParam(name = "nivel", required = false) String nivel) {
        SeguimientoResumenDto resumen = seguimientoService.resumen(periodo(idPeriodo));
        if (nivel == null || nivel.isBlank()) {
            return resumen;
        }
        String nivelBuscado = nivel.trim().toUpperCase(Locale.ROOT);
        if (!nivelBuscado.matches("ALTO|MEDIO|BAJO|SIN_RIESGO")) {
            throw new IllegalArgumentException("El nivel debe ser ALTO, MEDIO, BAJO o SIN_RIESGO.");
        }
        return new SeguimientoResumenDto(resumen.idPeriodo(), resumen.periodo(), resumen.estudiantes(),
                resumen.alto(), resumen.medio(), resumen.bajo(), resumen.sinRiesgo(),
                resumen.detalle().stream().filter(e -> nivelBuscado.equals(e.nivel())).toList());
    }

    @GetMapping("/estudiantes/{idEstudiante}")
    @Operation(summary = "Seguimiento de un estudiante en el periodo: nivel, motivos, cursos y desaprobados")
    public SeguimientoEstudianteDto verEstudiante(@PathVariable Long idEstudiante,
                                                  @RequestParam(name = "periodo", required = false) Long idPeriodo) {
        return seguimientoService.buscarEstudiante(periodo(idPeriodo), idEstudiante);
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
