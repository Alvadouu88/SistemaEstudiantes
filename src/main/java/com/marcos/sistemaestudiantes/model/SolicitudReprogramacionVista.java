package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.Immutable;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.OffsetDateTime;

/**
 * Vista de solo lectura v_solicitud_reprogramacion: solicitud con su sección, curso y docente.
 */
@Entity
@Immutable
@Table(name = "v_solicitud_reprogramacion")
@Getter
@NoArgsConstructor
public class SolicitudReprogramacionVista {

    @Id
    @Column(name = "id_solicitud")
    private Long id;

    @Column(name = "tipo")
    private String tipo;

    @Column(name = "id_seccion")
    private Long idSeccion;

    @Column(name = "codigo_seccion")
    private String codigoSeccion;

    @Column(name = "id_periodo")
    private Long idPeriodo;

    @Column(name = "codigo_curso")
    private String codigoCurso;

    @Column(name = "nombre_curso")
    private String nombreCurso;

    @Column(name = "id_docente")
    private Long idDocente;

    @Column(name = "docente")
    private String docente;

    @Column(name = "codigo_evaluacion")
    private String codigoEvaluacion;

    @Column(name = "nombre_evaluacion")
    private String nombreEvaluacion;

    @Column(name = "dia_semana")
    private Short diaSemana;

    @Column(name = "hora_inicio_original")
    private LocalTime horaInicioOriginal;

    @Column(name = "hora_fin_original")
    private LocalTime horaFinOriginal;

    @Column(name = "fecha_original")
    private LocalDate fechaOriginal;

    @Column(name = "fecha_nueva")
    private LocalDate fechaNueva;

    @Column(name = "hora_inicio_nueva")
    private LocalTime horaInicioNueva;

    @Column(name = "hora_fin_nueva")
    private LocalTime horaFinNueva;

    @Column(name = "motivo")
    private String motivo;

    @Column(name = "estado")
    private String estado;

    @Column(name = "id_solicitante")
    private Long idSolicitante;

    @Column(name = "solicitante")
    private String solicitante;

    @Column(name = "solicitado_en")
    private OffsetDateTime solicitadoEn;

    @Column(name = "resolutor")
    private String resolutor;

    @Column(name = "resuelto_en")
    private OffsetDateTime resueltoEn;

    @Column(name = "comentario_resolucion")
    private String comentarioResolucion;
}
