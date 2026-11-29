package com.marcos.sistemaestudiantes.dto;

import java.util.List;

// Seguimiento de un periodo: cuántos estudiantes hay por nivel y el detalle (los de mayor riesgo primero)
public record SeguimientoResumenDto(
        Long idPeriodo,
        String periodo,
        int estudiantes,
        int alto,
        int medio,
        int bajo,
        int sinRiesgo,
        List<SeguimientoEstudianteDto> detalle
) {
    public int getEnRiesgo() {
        return alto + medio + bajo;
    }
}
