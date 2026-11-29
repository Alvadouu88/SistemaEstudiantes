package com.marcos.sistemaestudiantes.dto;

import java.time.LocalDateTime;
import java.util.List;

public record UsuarioResponseDto(
        Long id,
        String nombreUsuario,
        String nombreMostrar,
        Boolean activo,
        List<String> roles,
        Long idDocente,
        String codigoDocente,
        String nombreDocente,
        LocalDateTime creadoEn
) {
    public boolean isRolAdministrador() {
        return roles.contains("ADMINISTRADOR");
    }

    public boolean isRolDocente() {
        return roles.contains("DOCENTE");
    }
}
