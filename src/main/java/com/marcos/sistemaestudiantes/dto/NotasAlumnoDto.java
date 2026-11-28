package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.util.Map;

// Notas de un alumno de la sección: idEvaluacion -> nota (sin las que aún no se registran)
public record NotasAlumnoDto(
        Long idDetalle,
        String codigoEstudiante,
        String alumno,
        Map<Long, BigDecimal> notas
) {}
