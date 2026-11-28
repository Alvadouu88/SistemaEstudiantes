package com.marcos.sistemaestudiantes.dto;

import java.util.List;

// Curso del plan con sus secciones en un periodo (tarjeta en Secciones)
public record CursoSeccionesDto(
        Long idPlanCurso,
        String codigoCurso,
        String nombreCurso,
        Short ciclo,
        String codigoPlan,
        int secciones,
        int matriculados,
        int cupoTotal,
        List<String> docentes
) {
    public int getOcupacion() {
        return cupoTotal == 0 ? 0 : Math.round(matriculados * 100f / cupoTotal);
    }
}
