package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.SeccionDocenteHistorial;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface SeccionDocenteHistorialRepository extends JpaRepository<SeccionDocenteHistorial, Long> {

    List<SeccionDocenteHistorial> findBySeccion_IdOrderByCambiadoEnDesc(Long idSeccion);
}
