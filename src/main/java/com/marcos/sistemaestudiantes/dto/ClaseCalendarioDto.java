package com.marcos.sistemaestudiantes.dto;

import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

/**
 * Clase del docente en el calendario semanal: sección, curso, horas y si es
 * reprogramada o tiene evaluaciones ese día.
 */
public record ClaseCalendarioDto(
        Long idSeccion,
        String codigoSeccion,
        String codigoCurso,
        String nombreCurso,
        LocalDate fecha,
        LocalTime horaInicio,
        LocalTime horaFin,
        String aula,
        boolean reprogramada,
        LocalDate fechaOriginal,
        List<String> evaluaciones
) {
    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("HH:mm");

    // Ej.: "08:00 – 10:00"
    public String getHorarioTexto() {
        return horaInicio.format(HORA) + " – " + horaFin.format(HORA);
    }

    public boolean isConEvaluacion() {
        return !evaluaciones.isEmpty();
    }

    // Minutos desde el inicio del calendario (para ubicar la tarjeta en la grilla)
    public long minutosDesde(LocalTime inicioCalendario) {
        LocalTime inicio = horaInicio.isBefore(inicioCalendario) ? inicioCalendario : horaInicio;
        return Duration.between(inicioCalendario, inicio).toMinutes();
    }

    // Duración visible dentro del calendario (recorta lo que empieza antes del inicio)
    public long minutosVisibles(LocalTime inicioCalendario) {
        LocalTime inicio = horaInicio.isBefore(inicioCalendario) ? inicioCalendario : horaInicio;
        return Math.max(Duration.between(inicio, horaFin).toMinutes(), 30);
    }
}
