package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.EstudianteRequestDto;
import com.marcos.sistemaestudiantes.dto.EstudianteResponseDto;
import com.marcos.sistemaestudiantes.dto.EstadoEstudianteRequestDto;
import com.marcos.sistemaestudiantes.dto.PaginaDto;
import com.marcos.sistemaestudiantes.service.EstudianteService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.net.URI;

/**
 * API REST de estudiantes (solo administrador).
 */
@RestController
@RequestMapping("/api/estudiantes")
@Tag(name = "Estudiantes", description = "Registro y administración de estudiantes")
public class EstudianteApiController {

    private final EstudianteService estudianteService;

    public EstudianteApiController(EstudianteService estudianteService) {
        this.estudianteService = estudianteService;
    }

    @GetMapping
    @Operation(summary = "Listar estudiantes (paginado, con búsqueda opcional por código, nombre o documento)")
    public PaginaDto<EstudianteResponseDto> listar(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(name = "q", required = false) String busqueda) {
        return PaginaDto.de(estudianteService.listarTodosPaginado(busqueda, Math.max(page, 0), Math.min(Math.max(size, 1), 100)));
    }

    @GetMapping("/{id}")
    @Operation(summary = "Obtener un estudiante por ID")
    public EstudianteResponseDto buscarPorId(@PathVariable Long id) {
        return estudianteService.buscarPorId(id);
    }

    @PostMapping
    @Operation(summary = "Registrar un estudiante")
    public ResponseEntity<EstudianteResponseDto> crear(@Valid @RequestBody EstudianteRequestDto dto) {
        EstudianteResponseDto creado = estudianteService.crear(dto);
        URI ubicacion = ServletUriComponentsBuilder.fromCurrentRequest()
                .path("/{id}").buildAndExpand(creado.id()).toUri();
        return ResponseEntity.created(ubicacion).body(creado);
    }

    @PutMapping("/{id}")
    @Operation(summary = "Actualizar un estudiante")
    public EstudianteResponseDto actualizar(@PathVariable Long id, @Valid @RequestBody EstudianteRequestDto dto) {
        return estudianteService.actualizar(id, dto);
    }

    @PatchMapping("/{id}/estado")
    @Operation(summary = "Cambiar el estado (ACTIVO, INACTIVO, EGRESADO o RETIRADO)")
    public EstudianteResponseDto cambiarEstado(@PathVariable Long id, @Valid @RequestBody EstadoEstudianteRequestDto dto) {
        estudianteService.cambiarEstado(id, dto.estado());
        return estudianteService.buscarPorId(id);
    }

    @DeleteMapping("/{id}")
    @Operation(summary = "Eliminar un estudiante (solo si no tiene registros relacionados)")
    public ResponseEntity<Void> eliminar(@PathVariable Long id) {
        estudianteService.eliminar(id);
        return ResponseEntity.noContent().build();
    }
}
