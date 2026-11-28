package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.repository.SeccionRepository;
import com.marcos.sistemaestudiantes.service.SolicitudReprogramacionService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;

import java.util.List;

/**
 * Docente: todas sus solicitudes de reprogramación y acceso a solicitar por sección.
 */
@Controller
@RequestMapping("/mis-solicitudes")
public class DocenteSolicitudesController {

    private final SolicitudReprogramacionService solicitudService;
    private final UsuarioSecurityService usuarioService;
    private final SeccionRepository seccionRepository;

    public DocenteSolicitudesController(SolicitudReprogramacionService solicitudService,
                                        UsuarioSecurityService usuarioService,
                                        SeccionRepository seccionRepository) {
        this.solicitudService = solicitudService;
        this.usuarioService = usuarioService;
        this.seccionRepository = seccionRepository;
    }

    @GetMapping
    public String listar(Authentication authentication, Model model) {
        Usuario usuario = usuarioService.obtenerUsuario(authentication.getName());
        List<Seccion> secciones = usuario.getDocente() == null ? List.of()
                : seccionRepository.findByDocenteId(usuario.getDocente().getId()).stream()
                .filter(s -> "ABIERTA".equals(s.getEstado()))
                .toList();

        model.addAttribute("solicitudes", solicitudService.listarDelUsuario(usuario.getId()));
        model.addAttribute("secciones", secciones);
        return "docente/solicitudes";
    }
}
