package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

// Fila de la lista de matrículas de un periodo
public record MatriculaResumenDto(
        Long id,
        Long idEstudiante,
        String codigoEstudiante,
        String estudiante,
        String plan,
        String periodo,
        LocalDate fechaMatricula,
        String estado,
        int cursosInscritos,
        BigDecimal creditos,
        String registradoPor
) {
    public String getEstadoTexto() {
        return MatriculaDetalleDto.textoEstado(estado);
    }
}
