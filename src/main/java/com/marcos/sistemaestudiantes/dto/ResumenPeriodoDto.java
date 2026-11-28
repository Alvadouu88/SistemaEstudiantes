package com.marcos.sistemaestudiantes.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Historial académico de un estudiante en un periodo: resumen y detalle por curso.
 */
public record ResumenPeriodoDto(
        String periodo,
        String estadoPeriodo,
        String estadoMatricula,
        String planEstudio,
        int cursosMatriculados,
        int cursosRetirados,
        BigDecimal creditos,
        BigDecimal horasSemanales,
        Short cicloRelativo,
        // Promedio ponderado del ciclo por créditos; nulo si aún no hay notas finales
        BigDecimal ponderadoCiclo,
        int cursosConNotaFinal,
        List<CursoPeriodoDto> cursos
) {

    public record CursoPeriodoDto(
            Long idDetalle,
            String codigoCurso,
            String nombreCurso,
            String codigoSeccion,
            String docente,
            String modalidad,
            List<String> horarios,
            BigDecimal horasSemanales,
            BigDecimal creditos,
            long nroVez,
            String estadoInscripcion,
            LocalDate fechaRetiro,
            List<NotaEvaluacionDto> evaluaciones,
            String formula,
            BigDecimal promedioParcial,
            Short notaFinal,
            String resultado,
            int sesionesCerradas,
            int asistencias,
            int faltas,
            BigDecimal porcentajeAsistencia,
            List<SesionAsistenciaDto> sesiones
    ) {
        // Texto del estado como en la ficha del estudiante
        public String getEstadoTexto() {
            return switch (resultado == null ? "" : resultado) {
                case "APROBADO" -> "Aprobado";
                case "DESAPROBADO" -> "Desaprobado";
                case "RETIRADO" -> "Retirado";
                default -> "En curso";
            };
        }
    }

    public record NotaEvaluacionDto(
            String codigo,
            String nombre,
            BigDecimal pesoPorcentaje,
            LocalDate fecha,
            BigDecimal nota
    ) {}

    public record SesionAsistenciaDto(
            LocalDate fecha,
            String tema,
            boolean asistio,
            boolean cerrada
    ) {}
}
