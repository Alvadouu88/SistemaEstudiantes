package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.*;

/**
 * Evaluación de una sección: instancia del esquema {@link EvaluacionCurso}.
 * La BD la crea automáticamente. Su fecha se calcula con los horarios y, si se
 * aprueba una {@link SolicitudReprogramacion}, toma la nueva fecha (vista v_evaluacion_seccion).
 */
@Entity
@Table(
        name = "evaluacion",
        uniqueConstraints = @UniqueConstraint(columnNames = {"id_seccion", "id_evaluacion_curso"})
)
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Evaluacion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_evaluacion")
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_seccion", nullable = false)
    private Seccion seccion;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_evaluacion_curso", nullable = false)
    private EvaluacionCurso evaluacionCurso;
}
