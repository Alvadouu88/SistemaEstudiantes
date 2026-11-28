package com.marcos.sistemaestudiantes.dto;

import com.marcos.sistemaestudiantes.repository.DashboardRepository.EsquemaIncompleto;
import com.marcos.sistemaestudiantes.repository.DashboardRepository.NotaPendiente;

import java.math.BigDecimal;
import java.util.List;

/**
 * Datos del dashboard del administrador para un periodo.
 * "Promedio vigente" de una inscripción = nota final si ya está cerrada; si no, el promedio parcial
 * de las notas registradas (sin redondear parciales).
 */
public record DashboardDto(
        Long idPeriodo,
        String periodo,
        String estadoPeriodo,
        Indicadores indicadores,
        List<AlumnoRiesgo> alumnosRiesgo,
        List<NotaPendiente> notasPendientes,
        List<EsquemaIncompleto> esquemasIncompletos,
        long solicitudesPendientes,
        List<RendimientoCurso> rendimientoCursos,
        List<BarraDistribucion> distribucion,
        int inscripcionesConPromedio
) {

    public record Indicadores(
            int estudiantes,
            int inscripciones,
            int seccionesAbiertas,
            int seccionesBorrador,
            int cupo,
            int inscritosEnAbiertas,
            int ocupacion,
            BigDecimal promedioGeneral,
            int cursosCerrados,
            Integer porcentajeAprobados
    ) {}

    public record AlumnoRiesgo(
            String codigo,
            String alumno,
            String curso,
            String seccion,
            BigDecimal promedioParcial,
            BigDecimal asistencia,
            List<String> motivos
    ) {}

    public record RendimientoCurso(
            String codigoCurso,
            String nombreCurso,
            int inscritos,
            BigDecimal promedio,
            int cerrados,
            Integer porcentajeAprobados
    ) {
        // Ancho de la barra del promedio sobre la escala 0–20
        public int getAnchoPromedio() {
            return promedio == null ? 0 : promedio.multiply(BigDecimal.valueOf(5)).intValue();
        }
    }

    public record BarraDistribucion(String rango, int cantidad, int altura, boolean aprobatoria) {}

    // Total de pendientes del administrador
    public int getTotalPendientes() {
        return (int) solicitudesPendientes + esquemasIncompletos.size() + indicadores.seccionesBorrador();
    }
}
