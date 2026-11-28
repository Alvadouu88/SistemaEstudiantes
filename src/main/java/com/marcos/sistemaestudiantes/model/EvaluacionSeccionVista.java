package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.Immutable;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Vista de solo lectura v_evaluacion_seccion: evaluación de la sección con
 * su fecha calculada según la semana, la sesión y los horarios.
 */
@Entity
@Immutable
@Table(name = "v_evaluacion_seccion")
@Getter
@NoArgsConstructor
public class EvaluacionSeccionVista {

    @Id
    @Column(name = "id_evaluacion")
    private Long id;

    @Column(name = "id_seccion")
    private Long idSeccion;

    @Column(name = "id_evaluacion_curso")
    private Long idEvaluacionCurso;

    @Column(name = "codigo")
    private String codigo;

    @Column(name = "nombre")
    private String nombre;

    @Column(name = "peso_porcentaje")
    private BigDecimal pesoPorcentaje;

    @Column(name = "semana")
    private Short semana;

    @Column(name = "sesion")
    private Short sesion;

    @Column(name = "fecha_programada")
    private LocalDate fechaProgramada;

    @Column(name = "fecha_reprogramada")
    private LocalDate fechaReprogramada;

    @Column(name = "motivo_reprogramacion")
    private String motivoReprogramacion;

    @Column(name = "fecha_efectiva")
    private LocalDate fechaEfectiva;

    @Column(name = "fecha_limite_notas")
    private LocalDate fechaLimiteNotas;
}
