package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.ComentarioRequestDto;
import com.marcos.sistemaestudiantes.dto.SolicitudDto;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.service.SolicitudReprogramacionService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * API REST de solicitudes de reprogramación para el administrador (revisar, aprobar, rechazar).
 */
@RestController
@RequestMapping("/api/solicitudes")
@Tag(name = "Solicitudes de reprogramación", description = "El administrador aprueba o rechaza lo que piden los docentes")
public class SolicitudApiController {

    private final SolicitudReprogramacionService solicitudService;
    private final UsuarioSecurityService usuarioService;

    public SolicitudApiController(SolicitudReprogramacionService solicitudService,
                                  UsuarioSecurityService usuarioService) {
        this.solicitudService = solicitudService;
        this.usuarioService = usuarioService;
    }

    @GetMapping
    @Operation(summary = "Listar solicitudes (filtro opcional: PENDIENTE, APROBADA o RECHAZADA)")
    public List<SolicitudDto> listar(@RequestParam(name = "estado", required = false) String estado) {
        if (estado != null && !estado.isBlank() && !estado.matches("PENDIENTE|APROBADA|RECHAZADA")) {
            throw new IllegalArgumentException("El estado debe ser PENDIENTE, APROBADA o RECHAZADA.");
        }
        return solicitudService.listar(estado);
    }

    @PostMapping("/{id}/aprobar")
    @Operation(summary = "Aprobar una solicitud (comentario opcional)")
    public ResponseEntity<Void> aprobar(@PathVariable Long id,
                                        @Valid @RequestBody(required = false) ComentarioRequestDto dto,
                                        Authentication authentication) {
        solicitudService.aprobar(id, administrador(authentication), dto == null ? null : dto.comentario());
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/{id}/rechazar")
    @Operation(summary = "Rechazar una solicitud (el comentario con el motivo es obligatorio)")
    public ResponseEntity<Void> rechazar(@PathVariable Long id,
                                         @Valid @RequestBody(required = false) ComentarioRequestDto dto,
                                         Authentication authentication) {
        solicitudService.rechazar(id, administrador(authentication), dto == null ? null : dto.comentario());
        return ResponseEntity.noContent().build();
    }

    // Método auxiliar privado
    private Usuario administrador(Authentication authentication) {
        return usuarioService.obtenerUsuario(authentication.getName());
    }
}
