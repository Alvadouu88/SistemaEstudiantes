package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotNull;

// Activar o desactivar un registro desde la API REST
public record ActivoRequestDto(
        @NotNull(message = "Indica si el registro queda activo (true) o inactivo (false).")
        Boolean activo
) {}
