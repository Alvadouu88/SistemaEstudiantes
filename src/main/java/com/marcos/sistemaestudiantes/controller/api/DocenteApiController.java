package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.DocenteRequestDto;
import com.marcos.sistemaestudiantes.dto.DocenteResponseDto;
import com.marcos.sistemaestudiantes.dto.ActivoRequestDto;
import com.marcos.sistemaestudiantes.dto.PaginaDto;
import com.marcos.sistemaestudiantes.service.DocenteService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.net.URI;

/**
 * API REST de docentes (solo administrador).
 */
@RestController
@RequestMapping("/api/docentes")
@Tag(name = "Docentes", description = "Registro y administración de docentes")
public class DocenteApiController {

    private final DocenteService docenteService;

    public DocenteApiController(DocenteService docenteService) {
        this.docenteService = docenteService;
    }

    @GetMapping
    @Operation(summary = "Listar docentes (paginado, con búsqueda opcional por código, nombre o documento)")
    public PaginaDto<DocenteResponseDto> listar(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(name = "q", required = false) String busqueda) {
        return PaginaDto.de(docenteService.listarTodosPaginado(busqueda, Math.max(page, 0), Math.min(Math.max(size, 1), 100)));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Obtener un docente por ID")
    public DocenteResponseDto buscarPorId(@PathVariable Long id) {
        return docenteService.buscarPorId(id);
    }

    @PostMapping
    @Operation(summary = "Registrar un docente")
    public ResponseEntity<DocenteResponseDto> crear(@Valid @RequestBody DocenteRequestDto dto) {
        DocenteResponseDto creado = docenteService.crear(dto);
        URI ubicacion = ServletUriComponentsBuilder.fromCurrentRequest()
                .path("/{id}").buildAndExpand(creado.id()).toUri();
        return ResponseEntity.created(ubicacion).body(creado);
    }

    @PutMapping("/{id}")
    @Operation(summary = "Actualizar un docente")
    public DocenteResponseDto actualizar(@PathVariable Long id, @Valid @RequestBody DocenteRequestDto dto) {
        return docenteService.actualizar(id, dto);
    }

    @PatchMapping("/{id}/estado")
    @Operation(summary = "Activar o desactivar un docente")
    public DocenteResponseDto cambiarEstado(@PathVariable Long id, @Valid @RequestBody ActivoRequestDto dto) {
        docenteService.cambiarEstado(id, dto.activo());
        return docenteService.buscarPorId(id);
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Eliminar un docente (solo si no tiene registros relacionados)")
    public ResponseEntity<Void> eliminar(@PathVariable Long id) {
        docenteService.eliminar(id);
        return ResponseEntity.noContent().build();
    }
}
