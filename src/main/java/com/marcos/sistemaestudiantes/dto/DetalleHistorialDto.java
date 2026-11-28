package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;

public record DetalleHistorialDto(
        String nombreCurso,
        String ciclo,
        String codigoEvaluacion,
        String nombreEvaluacion,
        BigDecimal nota,
        BigDecimal pesoPorcentaje,
        BigDecimal puntajeParcial
) {}
