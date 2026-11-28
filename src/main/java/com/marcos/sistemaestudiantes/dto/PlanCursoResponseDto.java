package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.util.List;

public record PlanCursoResponseDto(
        Long id,
        Short ciclo,
        String codigoCurso,
        String nombreCurso,
        BigDecimal creditos,
        BigDecimal horasSemanales,
        Short cantidadSesiones,
        List<PrerrequisitoDto> prerrequisitos,
        String codigoPlan
) {
    public record PrerrequisitoDto(Long id, String codigoCurso, String nombreCurso) {}

    public String getEtiqueta() {
        return codigoCurso + " - " + nombreCurso;
    }
}
