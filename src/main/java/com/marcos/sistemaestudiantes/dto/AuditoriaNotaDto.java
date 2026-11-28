package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record AuditoriaNotaDto(
        LocalDateTime fecha,
        String estudiante,
        String evaluacion,
        BigDecimal notaAnterior,
        BigDecimal notaNueva,
        String usuario,
        String motivo,
        Boolean fueraDePlazo
) {}
