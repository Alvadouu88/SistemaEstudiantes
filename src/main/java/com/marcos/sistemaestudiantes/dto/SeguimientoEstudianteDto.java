package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.util.List;

/**
 * Seguimiento académico de un estudiante en un periodo: nivel de riesgo, puntaje,
 * motivos, cursos del periodo y cursos desaprobados anteriores aún no aprobados.
 */
public record SeguimientoEstudianteDto(
        Long idEstudiante,
        String codigo,
        String estudiante,
        String plan,
        String nivel,
        int puntaje,
        BigDecimal promedio,
        Integer asistencia,
        List<String> motivos,
        List<CursoSeguimientoDto> cursos,
        List<DesaprobadoDto> desaprobados
) {
    public record CursoSeguimientoDto(
            Long idSeccion,
            Long idDocente,
            String codigoSeccion,
            String codigoCurso,
            String nombreCurso,
            Short ciclo,
            BigDecimal promedio,
            Short notaFinal,
            String resultado,
            Integer asistencia,
            int vez
    ) {}

    public record DesaprobadoDto(
            String codigoCurso,
            String nombreCurso,
            String periodo,
            Short notaFinal
    ) {}

    public String getNivelTexto() {
        return switch (nivel) {
            case "ALTO" -> "Riesgo alto";
            case "MEDIO" -> "Riesgo medio";
            case "BAJO" -> "Riesgo bajo";
            default -> "Sin riesgo";
        };
    }

    public boolean isEnRiesgo() {
        return !"SIN_RIESGO".equals(nivel);
    }
}
