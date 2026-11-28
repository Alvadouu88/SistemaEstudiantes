package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.UsuarioActualDto;
import com.marcos.sistemaestudiantes.model.Rol;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST: datos del usuario autenticado (sirve para probar las credenciales).
 */
@RestController
@RequestMapping("/api")
@Tag(name = "Autenticación", description = "Usuario autenticado y sus roles")
public class UsuarioApiController {

    private final UsuarioSecurityService usuarioService;

    public UsuarioApiController(UsuarioSecurityService usuarioService) {
        this.usuarioService = usuarioService;
    }

    @GetMapping("/yo")
    @Operation(summary = "Usuario autenticado, sus roles y su docente vinculado")
    public UsuarioActualDto verUsuarioActual(Authentication authentication) {
        Usuario usuario = usuarioService.obtenerUsuario(authentication.getName());
        return new UsuarioActualDto(
                usuario.getId(),
                usuario.getNombreUsuario(),
                usuario.getNombreMostrar(),
                usuario.getRoles().stream().map(Rol::getCodigo).sorted().toList(),
                usuario.getDocente() == null ? null : usuario.getDocente().getId());
    }
}
