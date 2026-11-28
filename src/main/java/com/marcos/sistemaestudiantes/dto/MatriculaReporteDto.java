package com.marcos.sistemaestudiantes.dto;

import java.time.LocalDate;

public record MatriculaReporteDto(
        Long idMatricula,
        LocalDate fechaMatricula,
        String estadoMatricula,
        String periodoNombre,
        String nombreUsuarioRegistro
) {}
