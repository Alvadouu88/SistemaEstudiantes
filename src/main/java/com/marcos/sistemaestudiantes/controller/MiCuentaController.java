package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.CambioContrasenaRequestDto;
import com.marcos.sistemaestudiantes.service.UsuarioService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

/**
 * Mi cuenta (cualquier usuario autenticado): datos del usuario y cambio de su contraseña.
 * Usa el sidebar del rol activo en la sesión.
 */
@Controller
@RequestMapping("/mi-cuenta")
public class MiCuentaController {

    private final UsuarioService usuarioService;
    private final UsuarioSecurityService usuarioSecurityService;

    public MiCuentaController(UsuarioService usuarioService, UsuarioSecurityService usuarioSecurityService) {
        this.usuarioService = usuarioService;
        this.usuarioSecurityService = usuarioSecurityService;
    }

    @GetMapping
    public String ver(Authentication authentication, HttpSession session, Model model) {
        String rolActivo = (String) session.getAttribute("rolActivo");
        if (rolActivo == null) {
            return "redirect:/seleccionar-rol";
        }
        Long id = usuarioSecurityService.obtenerUsuario(authentication.getName()).getId();
        model.addAttribute("cuenta", usuarioService.buscarPorId(id));
        model.addAttribute("rolActivo", rolActivo);
        return "mi-cuenta";
    }

    @PostMapping("/contrasena")
    public String cambiarContrasena(@Valid @ModelAttribute CambioContrasenaRequestDto dto,
                                    BindingResult bindingResult,
                                    Authentication authentication,
                                    RedirectAttributes redirectAttributes) {
        try {
            if (bindingResult.hasErrors()) {
                throw new IllegalArgumentException(bindingResult.getAllErrors().get(0).getDefaultMessage());
            }
            usuarioService.cambiarContrasenaPropia(authentication.getName(), dto);
            redirectAttributes.addFlashAttribute("exito", "Tu contraseña se cambió correctamente.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/mi-cuenta";
    }
}
