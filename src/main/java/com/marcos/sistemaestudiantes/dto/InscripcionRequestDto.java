package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotNull;

// Inscribir la matrícula en una sección (API REST)
public record InscripcionRequestDto(
        @NotNull(message = "Selecciona la sección.")
        Long idSeccion
) {}
