package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

// El usuario cambia su propia contraseña
public record CambioContrasenaRequestDto(
        @NotBlank(message = "Ingresa tu contraseña actual.")
        String actual,

        @NotBlank(message = "La contraseña nueva es obligatoria.")
        @Size(min = 8, max = 72, message = "La contraseña debe tener entre 8 y 72 caracteres.")
        String nueva,

        @NotBlank(message = "Confirma la contraseña nueva.")
        String confirmacion
) {}
