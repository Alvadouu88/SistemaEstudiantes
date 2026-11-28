package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;

@Entity
@Table(
        name = "evaluacion_curso",
        uniqueConstraints = @UniqueConstraint(columnNames = {"id_plan_curso", "id_periodo", "codigo"})
)
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class EvaluacionCurso {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_evaluacion_curso")
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_plan_curso", nullable = false)
    private PlanCurso planCurso;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_periodo", nullable = false)
    private PeriodoAcademico periodo;

    @Column(name = "codigo", nullable = false, length = 20)
    private String codigo;

    @Column(name = "nombre", nullable = false, length = 100)
    private String nombre;

    @Column(name = "peso_porcentaje", nullable = false, precision = 5, scale = 2)
    private BigDecimal pesoPorcentaje;

    // Semana del periodo (1 a 18)
    @Column(name = "semana", nullable = false)
    private Short semana;

    // 1 = primer horario de la sección en la semana, 2 = segundo
    @Column(name = "sesion", nullable = false)
    private Short sesion;
}
