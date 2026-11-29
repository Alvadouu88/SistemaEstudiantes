package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.ActivoRequestDto;
import com.marcos.sistemaestudiantes.dto.DocenteOpcionDto;
import com.marcos.sistemaestudiantes.dto.PaginaDto;
import com.marcos.sistemaestudiantes.dto.RestablecerContrasenaRequestDto;
import com.marcos.sistemaestudiantes.dto.UsuarioRequestDto;
import com.marcos.sistemaestudiantes.dto.UsuarioResponseDto;
import com.marcos.sistemaestudiantes.service.UsuarioService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.net.URI;
import java.util.List;

/**
 * API REST de usuarios (solo administrador). Los usuarios no se eliminan: se desactivan.
 */
@RestController
@RequestMapping("/api/usuarios")
@Tag(name = "Usuarios", description = "Cuentas de acceso, roles, docente vinculado y contraseñas")
public class UsuarioApiController {

    private final UsuarioService usuarioService;

    public UsuarioApiController(UsuarioService usuarioService) {
        this.usuarioService = usuarioService;
    }

    @GetMapping
    @Operation(summary = "Listar usuarios (paginado, búsqueda por usuario, nombre o código de docente)")
    public PaginaDto<UsuarioResponseDto> listar(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(name = "q", required = false) String busqueda) {
        return PaginaDto.de(usuarioService.listarTodosPaginado(busqueda, Math.max(page, 0), Math.min(Math.max(size, 1), 100)));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Obtener un usuario por ID")
    public UsuarioResponseDto buscarPorId(@PathVariable Long id) {
        return usuarioService.buscarPorId(id);
    }

    @GetMapping("/docentes-disponibles")
    @Operation(summary = "Docentes activos que aún no tienen usuario")
    public List<DocenteOpcionDto> listarDocentesDisponibles() {
        return usuarioService.listarDocentesSinUsuario();
    }

    @PostMapping
    @Operation(summary = "Crear un usuario (la contraseña es obligatoria; el rol DOCENTE exige idDocente)")
    public ResponseEntity<UsuarioResponseDto> crear(@Valid @RequestBody UsuarioRequestDto dto) {
        UsuarioResponseDto creado = usuarioService.crear(dto);
        URI ubicacion = ServletUriComponentsBuilder.fromCurrentRequest().path("/{id}").buildAndExpand(creado.id()).toUri();
        return ResponseEntity.created(ubicacion).body(usuarioService.buscarPorId(creado.id()));
    }

    @PutMapping("/{id}")
    @Operation(summary = "Actualizar un usuario (contraseña opcional)")
    public UsuarioResponseDto actualizar(@PathVariable Long id, @Valid @RequestBody UsuarioRequestDto dto,
                                         Authentication authentication) {
        return usuarioService.actualizar(id, dto, authentication.getName());
    }

    @PatchMapping("/{id}/estado")
    @Operation(summary = "Activar o desactivar un usuario")
    public UsuarioResponseDto cambiarEstado(@PathVariable Long id, @Valid @RequestBody ActivoRequestDto dto,
                                            Authentication authentication) {
        usuarioService.cambiarEstado(id, dto.activo(), authentication.getName());
        return usuarioService.buscarPorId(id);
    }

    @PutMapping("/{id}/contrasena")
    @Operation(summary = "Restablecer la contraseña de un usuario")
    public ResponseEntity<Void> restablecerContrasena(@PathVariable Long id, @Valid @RequestBody RestablecerContrasenaRequestDto dto) {
        usuarioService.restablecerContrasena(id, dto.nueva());
        return ResponseEntity.noContent().build();
    }
}
