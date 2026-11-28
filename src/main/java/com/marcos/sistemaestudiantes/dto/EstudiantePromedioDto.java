package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;

public record EstudiantePromedioDto(
        Long idEstudiante,
        String codigo,
        String nombres,
        String apellidos,
        BigDecimal promedioCalculado
) {}
