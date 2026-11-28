package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.Optional;

@Repository
public interface PeriodoAcademicoRepository extends JpaRepository<PeriodoAcademico, Long> {
    Optional<PeriodoAcademico> findByCodigo(String codigo);
    Optional<PeriodoAcademico> findByEstado(String estado);

    boolean existsByCodigoIgnoreCase(String codigo);

    boolean existsByCodigoIgnoreCaseAndIdNot(String codigo, Long id);

    boolean existsByEstadoAndIdNot(String estado, Long id);

    // Cruce de fechas con otro periodo: inicio <= fin del otro y fin >= inicio del otro
    boolean existsByFechaInicioLessThanEqualAndFechaFinGreaterThanEqual(LocalDate fin, LocalDate inicio);

    boolean existsByFechaInicioLessThanEqualAndFechaFinGreaterThanEqualAndIdNot(LocalDate fin, LocalDate inicio, Long id);
}
