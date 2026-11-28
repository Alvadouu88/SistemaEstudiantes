package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.service.CursoService;
import com.marcos.sistemaestudiantes.service.DocenteService;
import com.marcos.sistemaestudiantes.service.EstudianteService;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;

@Controller
@RequestMapping("/dashboard")
public class DashboardController {

    private final EstudianteService estudianteService;
    private final DocenteService docenteService;
    private final CursoService cursoService;

    public DashboardController(EstudianteService estudianteService, DocenteService docenteService, CursoService cursoService) {
        this.estudianteService = estudianteService;
        this.docenteService = docenteService;
        this.cursoService = cursoService;
    }

    @GetMapping("/principal")
    public String reporte(Model model) {
        model.addAttribute("totalEstudiantes", estudianteService.obtenerTotalEstudiantes());
        model.addAttribute("totalDocentes", docenteService.obtenerTotalDocentes());
        model.addAttribute("totalCursos", cursoService.obtenerTotalCursos());
        return "dashboards/principal";
    }
}
