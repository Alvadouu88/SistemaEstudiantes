package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Matrícula de un estudiante en un periodo con sus inscripciones (cursos inscritos y retirados).
 */
public record MatriculaDetalleDto(
        Long id,
        Long idEstudiante,
        String codigoEstudiante,
        String estudiante,
        String plan,
        Long idPeriodo,
        String periodo,
        String estadoPeriodo,
        LocalDate inicioMatricula,
        LocalDate finMatricula,
        LocalDate fechaMatricula,
        String estado,
        String registradoPor,
        List<InscripcionDto> inscripciones
) {
    public record InscripcionDto(
            Long idDetalle,
            Long idSeccion,
            String codigoSeccion,
            String codigoCurso,
            String nombreCurso,
            Short ciclo,
            BigDecimal creditos,
            String docente,
            List<String> horarios,
            String estado,
            LocalDate fechaRetiro
    ) {
        public boolean isInscrito() {
            return "INSCRITO".equals(estado);
        }
    }

    public static String textoEstado(String estado) {
        return switch (estado) {
            case "REGISTRADA" -> "Registrada";
            case "CONFIRMADA" -> "Confirmada";
            case "ANULADA" -> "Anulada";
            default -> estado;
        };
    }

    public String getEstadoTexto() {
        return textoEstado(estado);
    }

    // Ventana de matrícula: solo dentro de ella se inscriben cursos (retirar se puede hasta que cierre el periodo)
    public boolean isMatriculaAbierta() {
        LocalDate hoy = LocalDate.now();
        return !hoy.isBefore(inicioMatricula) && !hoy.isAfter(finMatricula);
    }

    // Se pueden retirar cursos, confirmar o anular mientras la matrícula está vigente y el periodo no cerró
    public boolean isEditable() {
        return ("REGISTRADA".equals(estado) || "CONFIRMADA".equals(estado)) && !"CERRADO".equals(estadoPeriodo);
    }

    // Una matrícula creada por error se elimina si sigue registrada y nunca tuvo cursos
    public boolean isEliminable() {
        return "REGISTRADA".equals(estado) && inscripciones.isEmpty() && !"CERRADO".equals(estadoPeriodo);
    }

    public int getCursosInscritos() {
        return (int) inscripciones.stream().filter(InscripcionDto::isInscrito).count();
    }

    public BigDecimal getCreditosInscritos() {
        return inscripciones.stream().filter(InscripcionDto::isInscrito)
                .map(InscripcionDto::creditos).reduce(BigDecimal.ZERO, BigDecimal::add);
    }
}
