package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.EvaluacionCurso;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface EvaluacionCursoRepository extends JpaRepository<EvaluacionCurso, Long> {

    List<EvaluacionCurso> findByPlanCurso_IdAndPeriodo_IdOrderBySemanaAscSesionAscCodigoAsc(Long idPlanCurso, Long idPeriodo);

    boolean existsByPlanCurso_IdAndPeriodo_IdAndCodigoIgnoreCase(Long idPlanCurso, Long idPeriodo, String codigo);

    boolean existsByPlanCurso_IdAndPeriodo_IdAndCodigoIgnoreCaseAndIdNot(Long idPlanCurso, Long idPeriodo, String codigo, Long id);

    boolean existsByPlanCurso_IdAndSesion(Long idPlanCurso, Short sesion);

    List<EvaluacionCurso> findByPeriodo_Id(Long idPeriodo);

    List<EvaluacionCurso> findByPlanCurso_Id(Long idPlanCurso);

    // Cursos que ya tienen esquema de evaluaciones en el periodo
    @Query("SELECT COUNT(DISTINCT e.planCurso.id) FROM EvaluacionCurso e WHERE e.periodo.id = :idPeriodo")
    long contarCursosConEsquema(@Param("idPeriodo") Long idPeriodo);

    // Copia el esquema de todos los cursos de un plan (fn_clonar_esquema_plan); devuelve los cursos copiados
    @Query(value = "SELECT fn_clonar_esquema_plan(:idPlan, :origen, :destino)", nativeQuery = true)
    Integer clonarEsquemaPlan(@Param("idPlan") Long idPlan,
                              @Param("origen") Long periodoOrigen,
                              @Param("destino") Long periodoDestino);

    @Query(value = "SELECT fn_clonar_esquema_evaluacion(:idPlanCurso, :origen, :destino)", nativeQuery = true)
    Integer clonarEsquema(@Param("idPlanCurso") Long idPlanCurso,
                          @Param("origen") Long periodoOrigen,
                          @Param("destino") Long periodoDestino);
}
