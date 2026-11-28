package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.EvaluacionSeccionVista;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface EvaluacionSeccionVistaRepository extends JpaRepository<EvaluacionSeccionVista, Long> {

    List<EvaluacionSeccionVista> findByIdSeccionOrderByFechaEfectivaAscCodigoAsc(Long idSeccion);
}
