package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.service.MatriculaService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;

@Controller
@RequestMapping("/matriculas")
public class MatriculaController {

    private final MatriculaService matriculaService;

    public MatriculaController(MatriculaService matriculaService) {
        this.matriculaService = matriculaService;
    }

    @GetMapping("/reporte")
    public String verReporte(Model model) {
        model.addAttribute("reporte", matriculaService.obtenerReporte());
        return "dashboards/reporteMatriculas";
    }
}
