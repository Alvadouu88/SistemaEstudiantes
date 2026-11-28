package com.marcos.sistemaestudiantes.dto;

import java.time.LocalDate;

// Periodo en el que el estudiante tiene matrícula
public record PeriodoMatriculaDto(
        Long idPeriodo,
        String codigo,
        LocalDate fechaInicio,
        String estadoPeriodo,
        String estadoMatricula
) {}
