package com.marcos.sistemaestudiantes.dto;

// Docente activo que se puede vincular a un usuario
public record DocenteOpcionDto(
        Long id,
        String codigo,
        String nombre
) {}
