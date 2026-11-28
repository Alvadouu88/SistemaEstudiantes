package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.CalificacionAuditoria;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface CalificacionAuditoriaRepository extends JpaRepository<CalificacionAuditoria, Long> {

    List<CalificacionAuditoria> findByCalificacion_DetalleMatricula_Seccion_IdOrderByRegistradoEnDesc(Long idSeccion);
}
