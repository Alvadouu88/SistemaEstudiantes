package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.util.List;

public record HistorialAcademicoResponseDto(
        List<DetalleHistorialDto> detalles,
        BigDecimal notaFinalAcumulada
) {}
