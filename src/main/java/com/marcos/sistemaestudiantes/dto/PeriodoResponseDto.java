package com.marcos.sistemaestudiantes.dto;

import java.time.LocalDate;

public record PeriodoResponseDto(
        Long id,
        String codigo,
        LocalDate fechaInicio,
        LocalDate fechaFin,
        LocalDate inicioMatricula,
        LocalDate finMatricula,
        String estado,
        long secciones,
        long cursosConEvaluaciones
) {
    public String getEstadoTexto() {
        return switch (estado) {
            case "PLANIFICADO" -> "Planificado";
            case "EN_CURSO" -> "En curso";
            case "CERRADO" -> "Cerrado";
            default -> estado;
        };
    }

    // Las fechas solo se editan mientras el periodo está planificado
    public boolean isEditable() {
        return "PLANIFICADO".equals(estado);
    }

    // Ventana de matrícula abierta hoy
    public boolean isMatriculaAbierta() {
        LocalDate hoy = LocalDate.now();
        return !"CERRADO".equals(estado) && !hoy.isBefore(inicioMatricula) && !hoy.isAfter(finMatricula);
    }

    public boolean isEliminable() {
        return "PLANIFICADO".equals(estado) && secciones == 0;
    }

    // Texto del botón para pasar al siguiente estado (null si ya está cerrado)
    public String getAccionSiguiente() {
        return switch (estado) {
            case "PLANIFICADO" -> "Iniciar periodo";
            case "EN_CURSO" -> "Cerrar periodo";
            default -> null;
        };
    }
}
