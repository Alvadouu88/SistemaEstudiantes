package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

// Cambio de estado de un estudiante desde la API REST
public record EstadoEstudianteRequestDto(
        @NotBlank(message = "El estado es obligatorio.")
        @Pattern(regexp = "ACTIVO|INACTIVO|EGRESADO|RETIRADO", message = "El estado debe ser ACTIVO, INACTIVO, EGRESADO o RETIRADO.")
        String estado
) {}
