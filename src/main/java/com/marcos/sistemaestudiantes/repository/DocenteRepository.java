package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.Docente;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface DocenteRepository extends JpaRepository<Docente, Long> {
    Optional<Docente> findByCodigo(String codigo);

    long countByActivo(Boolean activo);

    boolean existsByCodigoIgnoreCase(String codigo);

    boolean existsByCodigoIgnoreCaseAndIdNot(String codigo, Long id);

    boolean existsByTipoDocumentoAndNumeroDocumento(String tipoDocumento, String numeroDocumento);

    boolean existsByTipoDocumentoAndNumeroDocumentoAndIdNot(String tipoDocumento, String numeroDocumento, Long id);

    List<Docente> findByActivoTrue();

    // Búsqueda por código, documento, nombres, apellidos o correo (ignora mayúsculas)
    @Query("SELECT x FROM Docente x WHERE LOWER(x.codigo) LIKE LOWER(CONCAT('%', :texto, '%')) " +
            "OR LOWER(x.numeroDocumento) LIKE LOWER(CONCAT('%', :texto, '%')) " +
            "OR LOWER(CONCAT(x.nombres, ' ', x.apellidos)) LIKE LOWER(CONCAT('%', :texto, '%')) " +
            "OR LOWER(CONCAT(x.apellidos, ' ', x.nombres)) LIKE LOWER(CONCAT('%', :texto, '%')) " +
            "OR LOWER(COALESCE(x.correo, '')) LIKE LOWER(CONCAT('%', :texto, '%'))")
    Page<Docente> buscar(@Param("texto") String texto, Pageable pageable);
}
