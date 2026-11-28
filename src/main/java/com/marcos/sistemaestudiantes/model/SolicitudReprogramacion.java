package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.*;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.OffsetDateTime;

/**
 * Solicitud del docente para reprogramar una CLASE (horario + fecha -> nueva fecha y horas)
 * o una EVALUACION (nueva fecha). La resuelve un administrador.
 * La BD valida y completa fecha_original (evaluación), estado y fechas de registro.
 */
@Entity
@Table(name = "solicitud_reprogramacion")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class SolicitudReprogramacion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_solicitud")
    private Long id;

    // CLASE o EVALUACION
    @Column(name = "tipo", nullable = false, length = 20)
    private String tipo;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_evaluacion")
    private Evaluacion evaluacion;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_horario")
    private SeccionHorario horario;

    @Column(name = "fecha_original", nullable = false)
    private LocalDate fechaOriginal;

    @Column(name = "fecha_nueva", nullable = false)
    private LocalDate fechaNueva;

    @Column(name = "hora_inicio_nueva")
    private LocalTime horaInicioNueva;

    @Column(name = "hora_fin_nueva")
    private LocalTime horaFinNueva;

    @Column(name = "motivo", nullable = false, length = 250)
    private String motivo;

    // PENDIENTE, APROBADA o RECHAZADA
    @Column(name = "estado", nullable = false, length = 20)
    @Builder.Default
    private String estado = "PENDIENTE";

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "solicitado_por", nullable = false)
    private Usuario solicitadoPor;

    @Column(name = "solicitado_en", nullable = false, insertable = false, updatable = false)
    private OffsetDateTime solicitadoEn;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "resuelto_por")
    private Usuario resueltoPor;

    @Column(name = "resuelto_en", insertable = false, updatable = false)
    private OffsetDateTime resueltoEn;

    @Column(name = "comentario_resolucion", length = 250)
    private String comentarioResolucion;
}
