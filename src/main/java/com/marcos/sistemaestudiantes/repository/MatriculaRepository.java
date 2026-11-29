package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.Matricula;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface MatriculaRepository extends JpaRepository<Matricula, Long> {
    Optional<Matricula> findByEstudiantePlanIdAndPeriodoId(Long estudiantePlanId, Long periodoId);
    List<Matricula> findByPeriodoId(Long periodoId);

    boolean existsByPeriodo_Id(Long idPeriodo);

    // Matrículas del periodo, las más recientes primero
    List<Matricula> findByPeriodo_IdOrderByFechaMatriculaDescIdDesc(Long idPeriodo);

    // Matrícula del estudiante en el periodo (la BD permite una por plan y periodo)
    Optional<Matricula> findFirstByEstudiantePlan_Estudiante_IdAndPeriodo_Id(Long idEstudiante, Long idPeriodo);

    // Historial: matrículas del estudiante, la más reciente primero
    List<Matricula> findByEstudiantePlan_Estudiante_IdOrderByPeriodo_FechaInicioDesc(Long idEstudiante);

}