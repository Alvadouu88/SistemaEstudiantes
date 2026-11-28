package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.PeriodoMatriculaDto;
import com.marcos.sistemaestudiantes.service.EstudianteService;
import com.marcos.sistemaestudiantes.service.HistorialAcademicoService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;

import java.util.List;

/**
 * Historial académico de un alumno. Se abre desde el botón "Ver historial" de Estudiantes.
 */
@Controller
@RequestMapping("/historial")
public class HistorialAcademicoController {

    private final HistorialAcademicoService historialService;
    private final EstudianteService estudianteService;

    public HistorialAcademicoController(HistorialAcademicoService historialService, EstudianteService estudianteService) {
        this.historialService = historialService;
        this.estudianteService = estudianteService;
    }

    // El alumno se elige en la lista de Estudiantes
    @GetMapping
    public String elegirEstudiante() {
        return "redirect:/estudiantes";
    }

    // Periodos matriculados y resumen del periodo elegido
    @GetMapping("/{estudianteId}")
    public String verHistorial(
            @PathVariable("estudianteId") Long estudianteId,
            @RequestParam(name = "periodo", required = false) Long idPeriodo,
            Model model) {

        List<PeriodoMatriculaDto> periodos = historialService.listarPeriodos(estudianteId);
        Long periodoSeleccionado = periodos.stream()
                .map(PeriodoMatriculaDto::idPeriodo)
                .filter(id -> id.equals(idPeriodo))
                .findFirst()
                .orElse(periodos.isEmpty() ? null : periodos.get(0).idPeriodo());

        model.addAttribute("estudiante", estudianteService.buscarPorId(estudianteId));
        model.addAttribute("periodos", periodos);
        model.addAttribute("periodoSeleccionado", periodoSeleccionado);
        model.addAttribute("resumen", periodoSeleccionado == null ? null
                : historialService.resumenPeriodo(estudianteId, periodoSeleccionado));

        return "historial/historial";
    }
}
