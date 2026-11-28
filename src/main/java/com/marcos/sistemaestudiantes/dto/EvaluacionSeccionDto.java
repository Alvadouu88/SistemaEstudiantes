package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record EvaluacionSeccionDto(
        Long id,
        String codigo,
        String nombre,
        BigDecimal pesoPorcentaje,
        Short semana,
        Short sesion,
        LocalDate fechaProgramada,
        LocalDate fechaReprogramada,
        String motivoReprogramacion,
        LocalDate fechaEfectiva,
        LocalDate fechaLimiteNotas
) {
    // Se pueden registrar notas desde la fecha de la evaluación hasta 7 días después
    public boolean isEnPlazo() {
        LocalDate hoy = LocalDate.now();
        return fechaEfectiva != null && !hoy.isBefore(fechaEfectiva) && !hoy.isAfter(fechaLimiteNotas);
    }

    public boolean isPendiente() {
        return fechaEfectiva != null && LocalDate.now().isBefore(fechaEfectiva);
    }

    public boolean isReprogramada() {
        return fechaReprogramada != null;
    }
}
