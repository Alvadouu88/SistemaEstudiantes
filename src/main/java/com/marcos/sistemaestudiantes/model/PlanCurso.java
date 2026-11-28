package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.util.HashSet;
import java.util.Set;

@Entity
@Table(
        name = "plan_curso",
        uniqueConstraints = @UniqueConstraint(columnNames = {"id_plan", "id_curso"})
)
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PlanCurso {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_plan_curso")
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_plan", nullable = false)
    private PlanEstudio planEstudio;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_curso", nullable = false)
    private Curso curso;

    @Column(name = "ciclo", nullable = false)
    private Short ciclo;

    @Column(name = "creditos", nullable = false, precision = 4, scale = 1)
    private BigDecimal creditos;

    @Column(name = "horas_semanales", nullable = false, precision = 4, scale = 1)
    private BigDecimal horasSemanales;

    @Column(name = "cantidad_sesiones", nullable = false)
    private Short cantidadSesiones;

    @ManyToMany(fetch = FetchType.LAZY)
    @JoinTable(
            name = "plan_curso_prerrequisito",
            joinColumns = @JoinColumn(name = "id_plan_curso"),
            inverseJoinColumns = @JoinColumn(name = "id_plan_curso_requisito")
    )
    @Builder.Default
    private Set<PlanCurso> prerrequisitos = new HashSet<>();
}
