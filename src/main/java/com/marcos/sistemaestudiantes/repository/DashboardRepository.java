package com.marcos.sistemaestudiantes.repository;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Consultas de agregación para el dashboard (solo lectura).
 * Se usa JdbcTemplate porque son reportes sobre varias tablas y vistas, no entidades.
 */
@Repository
public class DashboardRepository {

    private final JdbcTemplate jdbc;

    public DashboardRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // Una fila por inscripción vigente del periodo, con su avance de notas y asistencia
    public record Inscripcion(
            Long idEstudiante,
            String codigoEstudiante,
            String alumno,
            Long idPlanCurso,
            String codigoCurso,
            String nombreCurso,
            String codigoSeccion,
            Short notaFinal,
            String resultado,
            BigDecimal promedioParcial,
            BigDecimal pesoEvaluado,
            int clasesCerradas,
            int asistencias
    ) {}

    public record ResumenSecciones(int abiertas, int borrador, int cupoAbiertas, int inscritosAbiertas) {}

    public record NotaPendiente(
            Long idSeccion,
            String codigoSeccion,
            String nombreCurso,
            String docente,
            String evaluacion,
            LocalDate fechaLimite,
            int faltantes
    ) {}

    public record EsquemaIncompleto(Long idCurso, String codigoCurso, String nombreCurso, BigDecimal sumaPesos, int secciones) {}

    public List<Inscripcion> inscripciones(Long idPeriodo) {
        String sql = """
                WITH notas AS (
                    SELECT c.id_detalle,
                           SUM(c.nota * ec.peso_porcentaje) / NULLIF(SUM(ec.peso_porcentaje), 0) AS promedio_parcial,
                           SUM(ec.peso_porcentaje) AS peso_evaluado
                    FROM calificacion c
                    JOIN evaluacion e ON e.id_evaluacion = c.id_evaluacion
                    JOIN evaluacion_curso ec ON ec.id_evaluacion_curso = e.id_evaluacion_curso
                    GROUP BY c.id_detalle
                ),
                asistencia_detalle AS (
                    SELECT a.id_detalle,
                           COUNT(*) FILTER (WHERE sc.estado = 'CERRADA') AS cerradas,
                           COUNT(*) FILTER (WHERE sc.estado = 'CERRADA' AND a.asistio) AS presentes
                    FROM asistencia a
                    JOIN sesion_clase sc ON sc.id_sesion = a.id_sesion
                    GROUP BY a.id_detalle
                )
                SELECT est.id_estudiante, est.codigo, est.apellidos || ', ' || est.nombres AS alumno,
                       pc.id_plan_curso, cu.codigo AS codigo_curso, cu.nombre AS nombre_curso, s.codigo AS codigo_seccion,
                       r.nota_final, r.resultado, n.promedio_parcial, n.peso_evaluado,
                       COALESCE(ad.cerradas, 0) AS cerradas, COALESCE(ad.presentes, 0) AS presentes
                FROM detalle_matricula dm
                JOIN matricula m ON m.id_matricula = dm.id_matricula
                JOIN estudiante_plan ep ON ep.id_estudiante_plan = m.id_estudiante_plan
                JOIN estudiante est ON est.id_estudiante = ep.id_estudiante
                JOIN seccion s ON s.id_seccion = dm.id_seccion
                JOIN plan_curso pc ON pc.id_plan_curso = s.id_plan_curso
                JOIN curso cu ON cu.id_curso = pc.id_curso
                JOIN v_resultado_curso r ON r.id_detalle = dm.id_detalle
                LEFT JOIN notas n ON n.id_detalle = dm.id_detalle
                LEFT JOIN asistencia_detalle ad ON ad.id_detalle = dm.id_detalle
                WHERE s.id_periodo = ?
                  AND dm.estado = 'INSCRITO'
                  AND m.estado <> 'ANULADA'
                """;
        return jdbc.query(sql, (rs, i) -> new Inscripcion(
                rs.getLong("id_estudiante"),
                rs.getString("codigo"),
                rs.getString("alumno"),
                rs.getLong("id_plan_curso"),
                rs.getString("codigo_curso"),
                rs.getString("nombre_curso"),
                rs.getString("codigo_seccion"),
                rs.getObject("nota_final") == null ? null : rs.getShort("nota_final"),
                rs.getString("resultado"),
                rs.getBigDecimal("promedio_parcial"),
                rs.getBigDecimal("peso_evaluado"),
                rs.getInt("cerradas"),
                rs.getInt("presentes")
        ), idPeriodo);
    }

    public ResumenSecciones resumenSecciones(Long idPeriodo) {
        String sql = """
                SELECT COUNT(*) FILTER (WHERE s.estado = 'ABIERTA') AS abiertas,
                       COUNT(*) FILTER (WHERE s.estado = 'BORRADOR') AS borrador,
                       COALESCE(SUM(s.cupo) FILTER (WHERE s.estado = 'ABIERTA'), 0) AS cupo,
                       COALESCE(SUM(i.inscritos) FILTER (WHERE s.estado = 'ABIERTA'), 0) AS inscritos
                FROM seccion s
                LEFT JOIN (
                    SELECT id_seccion, COUNT(*) AS inscritos
                    FROM detalle_matricula
                    WHERE estado = 'INSCRITO'
                    GROUP BY id_seccion
                ) i ON i.id_seccion = s.id_seccion
                WHERE s.id_periodo = ?
                """;
        return jdbc.queryForObject(sql, (rs, i) -> new ResumenSecciones(
                rs.getInt("abiertas"), rs.getInt("borrador"), rs.getInt("cupo"), rs.getInt("inscritos")), idPeriodo);
    }

    // Evaluaciones con el plazo de notas abierto hoy y alumnos aún sin nota
    public List<NotaPendiente> notasPendientes(Long idPeriodo) {
        String sql = """
                SELECT * FROM (
                    SELECT s.id_seccion, s.codigo AS codigo_seccion, cu.nombre AS nombre_curso,
                           d.apellidos || ', ' || d.nombres AS docente,
                           v.codigo AS evaluacion, v.fecha_limite_notas,
                           (SELECT COUNT(*) FROM detalle_matricula dm
                             WHERE dm.id_seccion = s.id_seccion AND dm.estado = 'INSCRITO')
                           - (SELECT COUNT(*) FROM calificacion c
                               JOIN detalle_matricula dm ON dm.id_detalle = c.id_detalle
                              WHERE c.id_evaluacion = v.id_evaluacion AND dm.estado = 'INSCRITO') AS faltantes
                    FROM v_evaluacion_seccion v
                    JOIN seccion s ON s.id_seccion = v.id_seccion
                    JOIN plan_curso pc ON pc.id_plan_curso = s.id_plan_curso
                    JOIN curso cu ON cu.id_curso = pc.id_curso
                    JOIN docente d ON d.id_docente = s.id_docente
                    WHERE s.id_periodo = ?
                      AND s.estado = 'ABIERTA'
                      AND CURRENT_DATE BETWEEN v.fecha_efectiva AND v.fecha_limite_notas
                ) t
                WHERE t.faltantes > 0
                ORDER BY t.fecha_limite_notas, t.codigo_seccion
                """;
        return jdbc.query(sql, (rs, i) -> new NotaPendiente(
                rs.getLong("id_seccion"),
                rs.getString("codigo_seccion"),
                rs.getString("nombre_curso"),
                rs.getString("docente"),
                rs.getString("evaluacion"),
                rs.getDate("fecha_limite_notas").toLocalDate(),
                rs.getInt("faltantes")
        ), idPeriodo);
    }

    // Cursos con secciones en el periodo cuyo esquema de evaluaciones no suma 100%
    public List<EsquemaIncompleto> esquemasIncompletos(Long idPeriodo) {
        String sql = """
                SELECT cu.id_curso, cu.codigo, cu.nombre,
                       COALESCE((SELECT SUM(ec.peso_porcentaje) FROM evaluacion_curso ec
                                  WHERE ec.id_plan_curso = pc.id_plan_curso AND ec.id_periodo = ?), 0) AS suma,
                       COUNT(s.id_seccion) AS secciones
                FROM seccion s
                JOIN plan_curso pc ON pc.id_plan_curso = s.id_plan_curso
                JOIN curso cu ON cu.id_curso = pc.id_curso
                WHERE s.id_periodo = ?
                  AND s.estado <> 'CANCELADA'
                GROUP BY cu.id_curso, cu.codigo, cu.nombre, pc.id_plan_curso
                HAVING COALESCE((SELECT SUM(ec.peso_porcentaje) FROM evaluacion_curso ec
                                  WHERE ec.id_plan_curso = pc.id_plan_curso AND ec.id_periodo = ?), 0) <> 100
                ORDER BY cu.codigo
                """;
        return jdbc.query(sql, (rs, i) -> new EsquemaIncompleto(
                rs.getLong("id_curso"),
                rs.getString("codigo"),
                rs.getString("nombre"),
                rs.getBigDecimal("suma"),
                rs.getInt("secciones")
        ), idPeriodo, idPeriodo, idPeriodo);
    }
}
