package com.marcos.sistemaestudiantes.dto;

public record DocenteEstadoDto(
        Long id,
        String codigo,
        String nombres,
        String apellidos,
        String correo,
        String telefono
) {}
