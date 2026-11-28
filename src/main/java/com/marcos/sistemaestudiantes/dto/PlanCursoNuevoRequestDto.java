package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.*;

import java.math.BigDecimal;

// Curso del catálogo que se agrega a la malla de un plan
public record PlanCursoNuevoRequestDto(
        @NotNull(message = "Selecciona el curso que quieres agregar.")
        Long idCurso,

        @NotNull(message = "El ciclo es obligatorio.")
        @Min(value = 1, message = "El ciclo debe estar entre 1 y 20.")
        @Max(value = 20, message = "El ciclo debe estar entre 1 y 20.")
        Short ciclo,

        @NotNull(message = "Los créditos son obligatorios.")
        @DecimalMin(value = "0.1", message = "Los créditos deben ser mayores que 0.")
        @DecimalMax(value = "999.9", message = "Los créditos no son válidos.")
        BigDecimal creditos,

        @NotNull(message = "Las horas semanales son obligatorias.")
        @DecimalMin(value = "0.1", message = "Las horas semanales deben ser mayores que 0.")
        @DecimalMax(value = "999.9", message = "Las horas semanales no son válidas.")
        BigDecimal horasSemanales,

        @NotNull(message = "La cantidad de sesiones es obligatoria.")
        @Min(value = 1, message = "Las sesiones deben ser 1 o 2.")
        @Max(value = 2, message = "Las sesiones deben ser 1 o 2.")
        Short cantidadSesiones
) {}
