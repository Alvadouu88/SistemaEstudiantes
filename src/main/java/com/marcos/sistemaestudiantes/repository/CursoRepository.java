package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.Curso;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface CursoRepository extends JpaRepository<Curso, Long> {
    Optional<Curso> findByCodigo(String codigo);
    boolean existsByCodigoIgnoreCase(String codigo);

    boolean existsByCodigoIgnoreCaseAndIdNot(String codigo, Long id);

    List<Curso> findByActivoTrue();

    long countByActivoTrue();

    Page<Curso> findByCodigoContainingIgnoreCaseOrNombreContainingIgnoreCase(String codigo, String nombre, Pageable pageable);
}