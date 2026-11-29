package com.marcos.sistemaestudiantes.dto;

// Estudiante que se puede matricular en el periodo (selector de "Nueva matrícula"); plan null si aún no tiene
public record EstudianteOpcionDto(
        Long id,
        String codigo,
        String nombre,
        String plan
) {}
