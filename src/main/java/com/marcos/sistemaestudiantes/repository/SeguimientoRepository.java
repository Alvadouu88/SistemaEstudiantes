package com.marcos.sistemaestudiantes.repository;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.util.List;

/**
 * Consultas del seguimiento académico (solo lectura): inscripciones del periodo con su
 * avance de notas y asistencia, y los cursos desaprobados de periodos anteriores.
 */
@Repository
public class SeguimientoRepository {

    private final JdbcTemplate jdbc;

    public SeguimientoRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // Una fila por curso inscrito en el periodo
    public record InscripcionSeguimiento(
            Long idEstudiante,
            String codigoEstudiante,
            String estudiante,
            String plan,
            Long idSeccion,
            Long idDocente,
            String codigoSeccion,
            String codigoCurso,
            String nombreCurso,
            Short ciclo,
            Short notaFinal,
            String resultado,
            BigDecimal promedioParcial,
            int clasesCerradas,
            int asistencias,
            int vez
    ) {}

    // Curso desaprobado en un periodo anterior que el estudiante aún no aprueba
    public record DesaprobadoPendiente(
            Long idEstudiante,
            String codigoCurso,
            String nombreCurso,
            String periodo,
            Short notaFinal
    ) {}

    public List<InscripcionSeguimiento> inscripciones(Long idPeriodo) {
        String sql = """
                WITH notas AS (
                    SELECT c.id_detalle,
                           SUM(c.nota * ec.peso_porcentaje) / NULLIF(SUM(ec.peso_porcentaje), 0) AS promedio_parcial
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
                SELECT est.id_estudiante, est.codigo, est.apellidos || ', ' || est.nombres AS estudiante,
                       pe.codigo AS plan, s.id_seccion, s.id_docente, s.codigo AS codigo_seccion,
                       cu.codigo AS codigo_curso, cu.nombre AS nombre_curso, pc.ciclo,
                       r.nota_final, r.resultado, n.promedio_parcial,
                       COALESCE(ad.cerradas, 0) AS cerradas, COALESCE(ad.presentes, 0) AS presentes,
                       (SELECT COUNT(*)
                          FROM detalle_matricula dm2
                          JOIN matricula m2 ON m2.id_matricula = dm2.id_matricula
                          JOIN estudiante_plan ep2 ON ep2.id_estudiante_plan = m2.id_estudiante_plan
                          JOIN periodo_academico p2 ON p2.id_periodo = m2.id_periodo
                          JOIN seccion s2 ON s2.id_seccion = dm2.id_seccion
                          JOIN plan_curso pc2 ON pc2.id_plan_curso = s2.id_plan_curso
                         WHERE ep2.id_estudiante = est.id_estudiante
                           AND pc2.id_curso = pc.id_curso
                           AND m2.estado <> 'ANULADA'
                           AND p2.fecha_inicio <= p.fecha_inicio) AS vez
                FROM detalle_matricula dm
                JOIN matricula m ON m.id_matricula = dm.id_matricula
                JOIN periodo_academico p ON p.id_periodo = m.id_periodo
                JOIN estudiante_plan ep ON ep.id_estudiante_plan = m.id_estudiante_plan
                JOIN plan_estudio pe ON pe.id_plan = ep.id_plan
                JOIN estudiante est ON est.id_estudiante = ep.id_estudiante
                JOIN seccion s ON s.id_seccion = dm.id_seccion
                JOIN plan_curso pc ON pc.id_plan_curso = s.id_plan_curso
                JOIN curso cu ON cu.id_curso = pc.id_curso
                JOIN v_resultado_curso r ON r.id_detalle = dm.id_detalle
                LEFT JOIN notas n ON n.id_detalle = dm.id_detalle
                LEFT JOIN asistencia_detalle ad ON ad.id_detalle = dm.id_detalle
                WHERE m.id_periodo = ?
                  AND dm.estado = 'INSCRITO'
                  AND m.estado <> 'ANULADA'
                ORDER BY est.apellidos, est.nombres, pc.ciclo, cu.nombre
                """;
        return jdbc.query(sql, (rs, i) -> new InscripcionSeguimiento(
                rs.getLong("id_estudiante"),
                rs.getString("codigo"),
                rs.getString("estudiante"),
                rs.getString("plan"),
                rs.getLong("id_seccion"),
                rs.getLong("id_docente"),
                rs.getString("codigo_seccion"),
                rs.getString("codigo_curso"),
                rs.getString("nombre_curso"),
                rs.getShort("ciclo"),
                rs.getObject("nota_final") == null ? null : rs.getShort("nota_final"),
                rs.getString("resultado"),
                rs.getBigDecimal("promedio_parcial"),
                rs.getInt("cerradas"),
                rs.getInt("presentes"),
                rs.getInt("vez")
        ), idPeriodo);
    }

    // Desaprobados de periodos que empezaron antes que el indicado y que no se aprobaron después (hasta ese periodo)
    public List<DesaprobadoPendiente> desaprobadosPendientes(Long idPeriodo) {
        String sql = """
                WITH resultados AS (
                    SELECT ep.id_estudiante, pc.id_curso, cu.codigo, cu.nombre, p.codigo AS periodo,
                           p.fecha_inicio, r.resultado, r.nota_final
                    FROM v_resultado_curso r
                    JOIN detalle_matricula dm ON dm.id_detalle = r.id_detalle
                    JOIN matricula m ON m.id_matricula = dm.id_matricula
                    JOIN periodo_academico p ON p.id_periodo = m.id_periodo
                    JOIN estudiante_plan ep ON ep.id_estudiante_plan = m.id_estudiante_plan
                    JOIN seccion s ON s.id_seccion = dm.id_seccion
                    JOIN plan_curso pc ON pc.id_plan_curso = s.id_plan_curso
                    JOIN curso cu ON cu.id_curso = pc.id_curso
                    WHERE m.estado <> 'ANULADA'
                      AND p.fecha_inicio < (SELECT fecha_inicio FROM periodo_academico WHERE id_periodo = ?)
                )
                SELECT d.id_estudiante, d.codigo, d.nombre, d.periodo, d.nota_final
                FROM resultados d
                WHERE d.resultado = 'DESAPROBADO'
                  AND NOT EXISTS (
                      SELECT 1 FROM resultados a
                      WHERE a.id_estudiante = d.id_estudiante
                        AND a.id_curso = d.id_curso
                        AND a.resultado = 'APROBADO'
                        AND a.fecha_inicio > d.fecha_inicio
                  )
                ORDER BY d.id_estudiante, d.fecha_inicio, d.codigo
                """;
        return jdbc.query(sql, (rs, i) -> new DesaprobadoPendiente(
                rs.getLong("id_estudiante"),
                rs.getString("codigo"),
                rs.getString("nombre"),
                rs.getString("periodo"),
                rs.getObject("nota_final") == null ? null : rs.getShort("nota_final")
        ), idPeriodo);
    }
}
