package com.marcos.sistemaestudiantes.dto;

public record SeccionResumenDto(
        Long id,
        String codigo,
        String codigoCurso,
        String nombreCurso,
        String periodo,
        String estado,
        Long idDocente,
        String docente,
        Integer matriculados,
        Short cupo
) {}
