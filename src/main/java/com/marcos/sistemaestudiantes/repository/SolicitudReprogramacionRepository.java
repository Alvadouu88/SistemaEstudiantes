package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.SolicitudReprogramacion;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface SolicitudReprogramacionRepository extends JpaRepository<SolicitudReprogramacion, Long> {

    long countByEstado(String estado);

    // Clases de una sección con solicitudes en cierto estado (para el calendario de clases)
    List<SolicitudReprogramacion> findByTipoAndEstadoAndHorario_Seccion_Id(String tipo, String estado, Long idSeccion);
}
