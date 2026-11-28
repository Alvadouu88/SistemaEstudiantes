package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Solicitud de reprogramación de una clase (API REST del docente).
 * La hora de fin se calcula con la duración del horario original.
 */
public record SolicitudClaseRequestDto(
        @NotNull(message = "La sección es obligatoria.")
        Long idSeccion,
        @NotNull(message = "El horario de la clase es obligatorio.")
        Long idHorario,
        @NotNull(message = "La fecha original de la clase es obligatoria.")
        LocalDate fechaOriginal,
        @NotNull(message = "La nueva fecha es obligatoria.")
        LocalDate fechaNueva,
        @NotNull(message = "La hora de inicio es obligatoria.")
        LocalTime horaInicio,
        @NotBlank(message = "El motivo es obligatorio.")
        @Size(max = 250, message = "El motivo no debe superar los 250 caracteres.")
        String motivo
) {}
