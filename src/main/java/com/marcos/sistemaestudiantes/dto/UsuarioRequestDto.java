package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.util.List;

/**
 * Alta o edición de un usuario. La contraseña es obligatoria solo al crear
 * (al editar se deja vacía; se cambia con "Restablecer contraseña").
 */
public record UsuarioRequestDto(
        @NotBlank(message = "El nombre de usuario es obligatorio.")
        @Size(min = 4, max = 50, message = "El nombre de usuario debe tener entre 4 y 50 caracteres.")
        @Pattern(regexp = "[A-Za-z0-9._-]+", message = "El nombre de usuario solo admite letras, números, punto, guion y guion bajo.")
        String nombreUsuario,

        @NotBlank(message = "El nombre a mostrar es obligatorio.")
        @Size(max = 150, message = "El nombre a mostrar no debe superar los 150 caracteres.")
        String nombreMostrar,

        @Size(max = 72, message = "La contraseña no debe superar los 72 caracteres.")
        String password,

        Long idDocente,

        @NotEmpty(message = "Asigna al menos un rol.")
        List<@Pattern(regexp = "ADMINISTRADOR|DOCENTE", message = "El rol debe ser ADMINISTRADOR o DOCENTE.") String> roles,

        Boolean activo
) {}
