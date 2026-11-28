package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

// Solicitud de reprogramación de una evaluación (API REST del docente)
public record SolicitudEvaluacionRequestDto(
        @NotNull(message = "La sección es obligatoria.")
        Long idSeccion,
        @NotNull(message = "La evaluación es obligatoria.")
        Long idEvaluacion,
        @NotNull(message = "La nueva fecha es obligatoria.")
        LocalDate fechaNueva,
        @NotBlank(message = "El motivo es obligatorio.")
        @Size(max = 250, message = "El motivo no debe superar los 250 caracteres.")
        String motivo
) {}
