package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;

public record EvaluacionCursoResponseDto(
        Long id,
        String codigo,
        String nombre,
        BigDecimal pesoPorcentaje,
        Short semana,
        Short sesion
) {}
