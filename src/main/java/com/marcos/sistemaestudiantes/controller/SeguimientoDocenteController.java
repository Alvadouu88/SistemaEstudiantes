package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.SeguimientoEstudianteDto;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.SeguimientoService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;

import java.util.List;

/**
 * Seguimiento académico del docente: estudiantes de sus secciones del periodo en curso
 * con su nivel de riesgo.
 */
@Controller
@RequestMapping("/mi-seguimiento")
public class SeguimientoDocenteController {

    private final SeguimientoService seguimientoService;
    private final EvaluacionCursoService evaluacionCursoService;
    private final UsuarioSecurityService usuarioService;

    public SeguimientoDocenteController(SeguimientoService seguimientoService,
                                        EvaluacionCursoService evaluacionCursoService,
                                        UsuarioSecurityService usuarioService) {
        this.seguimientoService = seguimientoService;
        this.evaluacionCursoService = evaluacionCursoService;
        this.usuarioService = usuarioService;
    }

    @GetMapping
    public String ver(Authentication authentication, Model model) {
        Usuario usuario = usuarioService.obtenerUsuario(authentication.getName());
        if (usuario.getDocente() == null) {
            return "redirect:/inicio?error=no_es_docente";
        }
        Long idDocente = usuario.getDocente().getId();
        Long periodo = evaluacionCursoService.periodoPorDefecto();
        List<SeguimientoEstudianteDto> estudiantes = periodo == null ? List.of()
                : seguimientoService.listarDelDocente(periodo, idDocente);

        model.addAttribute("idDocente", idDocente);
        model.addAttribute("estudiantes", estudiantes);
        return "docente/seguimiento";
    }
}
