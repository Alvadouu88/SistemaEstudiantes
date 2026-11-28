package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.*;

import java.math.BigDecimal;

public record EvaluacionCursoRequestDto(
        @NotBlank(message = "El código es obligatorio.")
        @Size(max = 20, message = "El código no debe superar los 20 caracteres.")
        String codigo,

        @NotBlank(message = "El nombre es obligatorio.")
        @Size(max = 100, message = "El nombre no debe superar los 100 caracteres.")
        String nombre,

        @NotNull(message = "El peso es obligatorio.")
        @DecimalMin(value = "0.01", message = "El peso debe ser mayor que 0.")
        @DecimalMax(value = "100", message = "El peso no debe superar 100.")
        BigDecimal pesoPorcentaje,

        @NotNull(message = "La semana es obligatoria.")
        @Min(value = 1, message = "La semana debe estar entre 1 y 18.")
        @Max(value = 18, message = "La semana debe estar entre 1 y 18.")
        Short semana,

        @NotNull(message = "La sesión es obligatoria.")
        @Min(value = 1, message = "La sesión debe ser 1 o 2.")
        @Max(value = 2, message = "La sesión debe ser 1 o 2.")
        Short sesion
) {}
