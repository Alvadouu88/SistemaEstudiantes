package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotNull;

// Nueva matrícula: estudiante en un periodo. idPlan solo se usa si el estudiante aún no tiene plan activo.
public record MatriculaRequestDto(
        @NotNull(message = "Selecciona el estudiante.")
        Long idEstudiante,
        @NotNull(message = "Selecciona el periodo académico.")
        Long idPeriodo,
        Long idPlan
) {}
