package com.marcos.sistemaestudiantes.model;

import jakarta.persistence.*;
import lombok.*;

import java.time.OffsetDateTime;

@Entity
@Table(name = "seccion_docente_historial")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class SeccionDocenteHistorial {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_historial")
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_seccion", nullable = false)
    private Seccion seccion;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_docente_anterior", nullable = false)
    private Docente docenteAnterior;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_docente_nuevo", nullable = false)
    private Docente docenteNuevo;

    @Column(name = "motivo", nullable = false, length = 250)
    private String motivo;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "cambiado_por", nullable = false)
    private Usuario cambiadoPor;

    @Column(name = "cambiado_en", nullable = false, insertable = false, updatable = false)
    private OffsetDateTime cambiadoEn;
}
