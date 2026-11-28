package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.ResultadoCursoVista;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface ResultadoCursoVistaRepository extends JpaRepository<ResultadoCursoVista, Long> {
}
