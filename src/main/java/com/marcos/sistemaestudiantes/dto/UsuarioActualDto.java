package com.marcos.sistemaestudiantes.dto;

import java.util.List;

// Usuario autenticado en la API REST
public record UsuarioActualDto(
        Long id,
        String nombreUsuario,
        String nombreMostrar,
        List<String> roles,
        Long idDocente
) {}
