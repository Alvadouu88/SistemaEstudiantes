package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.SolicitudReprogramacionVista;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface SolicitudReprogramacionVistaRepository extends JpaRepository<SolicitudReprogramacionVista, Long> {

    List<SolicitudReprogramacionVista> findAllByOrderBySolicitadoEnDesc();

    List<SolicitudReprogramacionVista> findByEstadoOrderBySolicitadoEnAsc(String estado);

    List<SolicitudReprogramacionVista> findByIdSolicitanteOrderBySolicitadoEnDesc(Long idUsuario);

    List<SolicitudReprogramacionVista> findByIdSeccionOrderBySolicitadoEnDesc(Long idSeccion);
}
