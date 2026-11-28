package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.CursoRequestDto;
import com.marcos.sistemaestudiantes.dto.CursoResponseDto;
import com.marcos.sistemaestudiantes.dto.ActivoRequestDto;
import com.marcos.sistemaestudiantes.dto.PaginaDto;
import com.marcos.sistemaestudiantes.service.CursoService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.net.URI;

/**
 * API REST de cursos (solo administrador).
 */
@RestController
@RequestMapping("/api/cursos")
@Tag(name = "Cursos", description = "Registro y administración de cursos")
public class CursoApiController {

    private final CursoService cursoService;

    public CursoApiController(CursoService cursoService) {
        this.cursoService = cursoService;
    }

    @GetMapping
    @Operation(summary = "Listar cursos (paginado, con búsqueda opcional por código o nombre)")
    public PaginaDto<CursoResponseDto> listar(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(name = "q", required = false) String busqueda) {
        return PaginaDto.de(cursoService.listarTodosPaginado(busqueda, Math.max(page, 0), Math.min(Math.max(size, 1), 100)));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Obtener un curso por ID")
    public CursoResponseDto buscarPorId(@PathVariable Long id) {
        return cursoService.buscarPorId(id);
    }

    @PostMapping
    @Operation(summary = "Registrar un curso")
    public ResponseEntity<CursoResponseDto> crear(@Valid @RequestBody CursoRequestDto dto) {
        CursoResponseDto creado = cursoService.crear(dto);
        URI ubicacion = ServletUriComponentsBuilder.fromCurrentRequest()
                .path("/{id}").buildAndExpand(creado.id()).toUri();
        return ResponseEntity.created(ubicacion).body(creado);
    }

    @PutMapping("/{id}")
    @Operation(summary = "Actualizar un curso")
    public CursoResponseDto actualizar(@PathVariable Long id, @Valid @RequestBody CursoRequestDto dto) {
        return cursoService.actualizar(id, dto);
    }

    @PatchMapping("/{id}/estado")
    @Operation(summary = "Activar o desactivar un curso")
    public CursoResponseDto cambiarEstado(@PathVariable Long id, @Valid @RequestBody ActivoRequestDto dto) {
        cursoService.cambiarEstado(id, dto.activo());
        return cursoService.buscarPorId(id);
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Eliminar un curso (solo si no tiene registros relacionados)")
    public ResponseEntity<Void> eliminar(@PathVariable Long id) {
        cursoService.eliminar(id);
        return ResponseEntity.noContent().build();
    }
}
