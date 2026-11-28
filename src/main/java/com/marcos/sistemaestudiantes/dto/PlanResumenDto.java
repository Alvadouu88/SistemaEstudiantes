package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;

// Plan de estudios para la tarjeta de Malla curricular
public record PlanResumenDto(
        Long id,
        String codigo,
        String nombre,
        String carrera,
        String estado,
        Short cantidadCiclos,
        int cursos,
        BigDecimal creditos,
        int prerrequisitos
) {
    public String getEstadoTexto() {
        return switch (estado) {
            case "VIGENTE" -> "Vigente";
            case "INACTIVO" -> "Inactivo";
            default -> "Borrador";
        };
    }
}
