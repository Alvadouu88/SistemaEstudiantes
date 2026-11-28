package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.*;

import java.math.BigDecimal;
import java.time.OffsetDateTime;

/**
 * Registro de cada cambio de nota. Lo escribe la BD (trg_auditar_calificacion).
 */
@Entity
@Table(name = "calificacion_auditoria")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class CalificacionAuditoria {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_auditoria")
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_calificacion", nullable = false)
    private Calificacion calificacion;

    @Column(name = "nota_anterior", precision = 4, scale = 2)
    private BigDecimal notaAnterior;

    @Column(name = "nota_nueva", nullable = false, precision = 4, scale = 2)
    private BigDecimal notaNueva;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_usuario", nullable = false)
    private Usuario usuario;

    @Column(name = "motivo", length = 250)
    private String motivo;

    @Column(name = "fuera_de_plazo", nullable = false)
    private Boolean fueraDePlazo;

    @Column(name = "registrado_en", nullable = false, insertable = false, updatable = false)
    private OffsetDateTime registradoEn;
}
