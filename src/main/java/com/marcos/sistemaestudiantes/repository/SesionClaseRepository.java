package com.marcos.sistemaestudiantes.repository;

import com.marcos.sistemaestudiantes.model.SesionClase;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;

@Repository
public interface SesionClaseRepository extends JpaRepository<SesionClase, Long> {

    List<SesionClase> findBySeccion_IdOrderByFechaDesc(Long idSeccion);

    // Crea la sesión y registra a los inscritos como presentes (fn_abrir_asistencia)
    @Transactional
    @Query(value = "SELECT fn_abrir_asistencia(:idSeccion, :idHorario, :fecha, :tema, :idUsuario)", nativeQuery = true)
    Long abrirAsistencia(@Param("idSeccion") Long idSeccion,
                         @Param("idHorario") Long idHorario,
                         @Param("fecha") LocalDate fecha,
                         @Param("tema") String tema,
                         @Param("idUsuario") Long idUsuario);

    // Cierra la sesión registrando quién y cuándo (fn_cerrar_asistencia)
    @Transactional
    @Query(value = "SELECT presentes FROM fn_cerrar_asistencia(:idSesion, :idUsuario)", nativeQuery = true)
    Integer cerrarAsistencia(@Param("idSesion") Long idSesion,
                             @Param("idUsuario") Long idUsuario);
}
