package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.format.annotation.DateTimeFormat;

import java.time.LocalDate;

public record PeriodoRequestDto(
        @NotBlank(message = "El código es obligatorio.")
        @Size(max = 20, message = "El código no debe superar los 20 caracteres.")
        String codigo,

        @NotNull(message = "La fecha de inicio es obligatoria.")
        @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
        LocalDate fechaInicio,

        @NotNull(message = "La fecha de fin es obligatoria.")
        @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
        LocalDate fechaFin,

        @NotNull(message = "El inicio de matrícula es obligatorio.")
        @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
        LocalDate inicioMatricula,

        @NotNull(message = "El fin de matrícula es obligatorio.")
        @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
        LocalDate finMatricula,

        // Opcional al crear: periodo del que se copian los esquemas de evaluación
        Long periodoOrigen
) {}
