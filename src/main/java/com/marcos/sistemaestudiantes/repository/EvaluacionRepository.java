package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.Evaluacion;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface EvaluacionRepository extends JpaRepository<Evaluacion, Long> {
    List<Evaluacion> findBySeccionId(Long seccionId);

    Optional<Evaluacion> findByIdAndSeccion_Id(Long id, Long seccionId);
}
