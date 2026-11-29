package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.DetalleMatricula;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

@Repository
public interface DetalleMatriculaRepository extends JpaRepository<DetalleMatricula, Long> {

    List<DetalleMatricula> findBySeccion_IdAndEstado(Long idSeccion, String estado);

    // Inscripciones activas de todas las matrículas del periodo (para la lista de matrículas)
    List<DetalleMatricula> findByMatricula_Periodo_IdAndEstado(Long idPeriodo, String estado);

    Optional<DetalleMatricula> findByMatricula_IdAndSeccion_Id(Long idMatricula, Long idSeccion);

    boolean existsByMatricula_IdAndEstado(Long idMatricula, String estado);

    // Cursos del plan aprobados por el estudiante en periodos que empezaron antes de la fecha indicada
    @Query(value = """
            SELECT DISTINCT s.id_plan_curso
            FROM v_resultado_curso r
            JOIN detalle_matricula dm ON dm.id_detalle = r.id_detalle
            JOIN matricula m ON m.id_matricula = dm.id_matricula
            JOIN periodo_academico p ON p.id_periodo = m.id_periodo
            JOIN seccion s ON s.id_seccion = dm.id_seccion
            WHERE m.id_estudiante_plan = :idEstudiantePlan
              AND r.resultado = 'APROBADO'
              AND p.fecha_inicio < :fechaInicio
            """, nativeQuery = true)
    List<Long> idsPlanCursoAprobados(@Param("idEstudiantePlan") Long idEstudiantePlan,
                                     @Param("fechaInicio") LocalDate fechaInicio);

    boolean existsByMatricula_Id(Long idMatricula);

    List<DetalleMatricula> findByMatricula_IdOrderBySeccion_PlanCurso_CicloAscSeccion_PlanCurso_Curso_NombreAsc(Long idMatricula);

    // Número de vez que el estudiante lleva el curso (hasta el periodo indicado, inclusive)
    @Query("SELECT COUNT(d) FROM DetalleMatricula d " +
            "WHERE d.matricula.estudiantePlan.estudiante.id = :idEstudiante " +
            "AND d.seccion.planCurso.curso.id = :idCurso " +
            "AND d.matricula.periodo.fechaInicio <= :fechaInicio")
    long contarVecesCurso(@Param("idEstudiante") Long idEstudiante,
                          @Param("idCurso") Long idCurso,
                          @Param("fechaInicio") LocalDate fechaInicio);
}