package com.marcos.sistemaestudiantes.dto;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;

public record SolicitudDto(
        Long id,
        String tipo,
        Long idSeccion,
        String codigoSeccion,
        String codigoCurso,
        String nombreCurso,
        String docente,
        String codigoEvaluacion,
        String nombreEvaluacion,
        Short diaSemana,
        LocalTime horaInicioOriginal,
        LocalTime horaFinOriginal,
        LocalDate fechaOriginal,
        LocalDate fechaNueva,
        LocalTime horaInicioNueva,
        LocalTime horaFinNueva,
        String motivo,
        String estado,
        String solicitante,
        LocalDateTime solicitadoEn,
        String resolutor,
        LocalDateTime resueltoEn,
        String comentarioResolucion
) {
    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("HH:mm");

    public boolean isClase() {
        return "CLASE".equals(tipo);
    }

    public boolean isPendiente() {
        return "PENDIENTE".equals(estado);
    }

    public String getTipoTexto() {
        return isClase() ? "Clase" : "Evaluación";
    }

    public String getEstadoTexto() {
        return switch (estado) {
            case "PENDIENTE" -> "Pendiente";
            case "APROBADA" -> "Aprobada";
            case "RECHAZADA" -> "Rechazada";
            default -> estado;
        };
    }

    // Qué se reprograma: "PC1 · Práctica Calificada 1" o "Clase 08:00–10:00"
    public String getDetalle() {
        return isClase()
                ? "Clase " + horaInicioOriginal.format(HORA) + " – " + horaFinOriginal.format(HORA)
                : codigoEvaluacion + " · " + nombreEvaluacion;
    }

    // Nuevo horario de la clase (solo CLASE)
    public String getHorarioNuevo() {
        return isClase() ? horaInicioNueva.format(HORA) + " – " + horaFinNueva.format(HORA) : null;
    }
}
