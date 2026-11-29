package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.CambioContrasenaRequestDto;
import com.marcos.sistemaestudiantes.dto.UsuarioActualDto;
import com.marcos.sistemaestudiantes.model.Rol;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import com.marcos.sistemaestudiantes.service.UsuarioService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * API REST: cuenta del usuario autenticado (datos, roles y cambio de su contraseña).
 */
@RestController
@RequestMapping("/api")
@Tag(name = "Mi cuenta", description = "Usuario autenticado, sus roles y su contraseña")
public class CuentaApiController {

    private final UsuarioSecurityService usuarioService;
    private final UsuarioService gestionUsuarios;

    public CuentaApiController(UsuarioSecurityService usuarioService, UsuarioService gestionUsuarios) {
        this.usuarioService = usuarioService;
        this.gestionUsuarios = gestionUsuarios;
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

    @PatchMapping("/yo/contrasena")
    @Operation(summary = "Cambiar mi contraseña (contraseña actual, nueva y confirmación)")
    public ResponseEntity<Void> cambiarContrasena(@Valid @RequestBody CambioContrasenaRequestDto dto, Authentication authentication) {
        gestionUsuarios.cambiarContrasenaPropia(authentication.getName(), dto);
        return ResponseEntity.noContent().build();
    }
}
