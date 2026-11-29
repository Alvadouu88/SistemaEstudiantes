package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.Usuario;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface UsuarioRepository extends JpaRepository<Usuario, Long> {
    Optional<Usuario> findByNombreUsuario(String nombreUsuario);
    Optional<Usuario> findByDocenteId(Long docenteId);
    boolean existsByNombreUsuario(String nombreUsuario);

    boolean existsByNombreUsuarioAndIdNot(String nombreUsuario, Long id);

    boolean existsByDocente_IdAndIdNot(Long idDocente, Long id);

    boolean existsByDocente_Id(Long idDocente);

    // Búsqueda por usuario, nombre a mostrar o docente vinculado
    @Query("SELECT u FROM Usuario u LEFT JOIN u.docente d " +
            "WHERE LOWER(u.nombreUsuario) LIKE LOWER(CONCAT('%', :texto, '%')) " +
            "OR LOWER(u.nombreMostrar) LIKE LOWER(CONCAT('%', :texto, '%')) " +
            "OR LOWER(COALESCE(d.codigo, '')) LIKE LOWER(CONCAT('%', :texto, '%'))")
    Page<Usuario> buscar(@Param("texto") String texto, Pageable pageable);

    // Administradores activos (debe quedar al menos uno)
    @Query("SELECT COUNT(DISTINCT u) FROM Usuario u JOIN u.roles r WHERE r.codigo = 'ADMINISTRADOR' AND u.activo = true")
    long contarAdministradoresActivos();

    // Docentes que ya tienen usuario
    @Query("SELECT u.docente.id FROM Usuario u WHERE u.docente IS NOT NULL")
    List<Long> idsDocentesConUsuario();
}