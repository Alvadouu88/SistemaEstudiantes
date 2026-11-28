package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.service.DashboardService;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;

@Controller
@RequestMapping("/dashboard")
public class DashboardController {

    private final DashboardService dashboardService;
    private final EvaluacionCursoService evaluacionCursoService;

    public DashboardController(DashboardService dashboardService, EvaluacionCursoService evaluacionCursoService) {
        this.dashboardService = dashboardService;
        this.evaluacionCursoService = evaluacionCursoService;
    }

    // Por defecto, el periodo en curso
    @GetMapping("/principal")
    public String principal(@RequestParam(name = "periodo", required = false) Long idPeriodo, Model model) {
        Long periodo = idPeriodo != null ? idPeriodo : evaluacionCursoService.periodoPorDefecto();

        model.addAttribute("periodos", evaluacionCursoService.listarPeriodos());
        model.addAttribute("dashboard", periodo == null ? null : dashboardService.obtener(periodo));
        return "dashboards/principal";
    }
}
