package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.PeriodoResponseDto;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.PeriodoAcademicoService;
import com.marcos.sistemaestudiantes.service.SeguimientoService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;

import java.util.List;

/**
 * Seguimiento académico (administrador): nivel de riesgo de los estudiantes del periodo
 * según calificaciones, asistencia y cursos desaprobados.
 */
@Controller
@RequestMapping("/seguimiento")
public class SeguimientoController {

    private final SeguimientoService seguimientoService;
    private final PeriodoAcademicoService periodoService;
    private final EvaluacionCursoService evaluacionCursoService;

    public SeguimientoController(SeguimientoService seguimientoService,
                                 PeriodoAcademicoService periodoService,
                                 EvaluacionCursoService evaluacionCursoService) {
        this.seguimientoService = seguimientoService;
        this.periodoService = periodoService;
        this.evaluacionCursoService = evaluacionCursoService;
    }

    @GetMapping
    public String ver(@RequestParam(name = "periodo", required = false) Long idPeriodo,
                      @RequestParam(name = "nivel", required = false) String nivel,
                      Model model) {
        Long periodo = idPeriodo != null ? idPeriodo : evaluacionCursoService.periodoPorDefecto();
        List<PeriodoResponseDto> periodos = periodoService.listar();

        model.addAttribute("periodos", periodos);
        model.addAttribute("periodoSeleccionado", periodo);
        model.addAttribute("nivelSeleccionado", nivel == null ? "" : nivel);
        model.addAttribute("seguimiento", periodo == null ? null : seguimientoService.resumen(periodo));
        return "seguimiento/seguimiento";
    }
}
