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