package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.Immutable;

import java.math.BigDecimal;

/**
 * Vista de solo lectura v_resultado_curso: promedio del estudiante en un curso.
 * El promedio ponderado no redondea parciales; la nota final se redondea al final.
 */
@Entity
@Immutable
@Table(name = "v_resultado_curso")
@Getter
@NoArgsConstructor
public class ResultadoCursoVista {

    @Id
    @Column(name = "id_detalle")
    private Long idDetalle;

    @Column(name = "evaluaciones")
    private Long evaluaciones;

    @Column(name = "calificaciones_registradas")
    private Long calificacionesRegistradas;

    @Column(name = "promedio_ponderado")
    private BigDecimal promedioPonderado;

    // Nula mientras falten notas o el esquema no sume 100%
    @Column(name = "nota_final")
    private Short notaFinal;

    // APROBADO, DESAPROBADO, PENDIENTE o RETIRADO
    @Column(name = "resultado")
    private String resultado;
}
