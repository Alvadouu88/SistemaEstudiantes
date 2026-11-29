package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.util.List;

/**
 * Sección abierta del plan del estudiante en la que se puede inscribir.
 * Cupo, cruces y prerrequisitos los valida la BD al inscribir.
 */
public record SeccionDisponibleDto(
        Long idSeccion,
        String codigoSeccion,
        String codigoCurso,
        String nombreCurso,
        Short ciclo,
        BigDecimal creditos,
        String docente,
        List<String> horarios,
        Integer matriculados,
        Short cupo,
        List<String> prerrequisitos,
        // Prerrequisitos que el estudiante aún no aprueba (la BD rechazaría la inscripción)
        List<String> prerrequisitosPendientes
) {
    public boolean isFaltaPrerrequisito() {
        return !prerrequisitosPendientes.isEmpty();
    }

    public boolean isSinCupo() {
        return matriculados != null && cupo != null && matriculados >= cupo;
    }
}
