package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.service.SolicitudReprogramacionService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.util.Set;

/**
 * Administrador: solicitudes de reprogramación de clases y evaluaciones.
 */
@Controller
@RequestMapping("/solicitudes")
public class SolicitudAdminController {

    private static final Set<String> ESTADOS = Set.of("PENDIENTE", "APROBADA", "RECHAZADA");

    private final SolicitudReprogramacionService solicitudService;
    private final UsuarioSecurityService usuarioService;

    public SolicitudAdminController(SolicitudReprogramacionService solicitudService, UsuarioSecurityService usuarioService) {
        this.solicitudService = solicitudService;
        this.usuarioService = usuarioService;
    }

    @GetMapping
    public String listar(@RequestParam(name = "estado", defaultValue = "PENDIENTE") String estado, Model model) {
        String filtro = ESTADOS.contains(estado) ? estado : "";
        model.addAttribute("estado", filtro);
        model.addAttribute("solicitudes", solicitudService.listar(filtro));
        return "solicitudes/solicitudes";
    }

    @PostMapping("/{id}/aprobar")
    public String aprobar(@PathVariable Long id,
                          @RequestParam(name = "comentario", required = false) String comentario,
                          Authentication authentication,
                          RedirectAttributes redirectAttributes) {
        try {
            solicitudService.aprobar(id, usuarioService.obtenerUsuario(authentication.getName()), comentario);
            redirectAttributes.addFlashAttribute("exito", "Solicitud aprobada. La nueva fecha ya rige para la sección.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/solicitudes";
    }

    @PostMapping("/{id}/rechazar")
    public String rechazar(@PathVariable Long id,
                           @RequestParam(name = "comentario", required = false) String comentario,
                           Authentication authentication,
                           RedirectAttributes redirectAttributes) {
        try {
            solicitudService.rechazar(id, usuarioService.obtenerUsuario(authentication.getName()), comentario);
            redirectAttributes.addFlashAttribute("exito", "Solicitud rechazada.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/solicitudes";
    }
}
