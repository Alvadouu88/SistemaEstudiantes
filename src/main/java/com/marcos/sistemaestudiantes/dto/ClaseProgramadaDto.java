package com.marcos.sistemaestudiantes.dto;

import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.Locale;

/**
 * Una clase concreta de una sección: un horario en una fecha, o una clase
 * reprogramada (fecha y horas nuevas) por una solicitud aprobada.
 */
public record ClaseProgramadaDto(
        Long idHorario,
        LocalDate fecha,
        LocalTime horaInicio,
        LocalTime horaFin,
        String aula,
        boolean reprogramada,
        LocalDate fechaOriginal
) {
    private static final DateTimeFormatter FECHA = DateTimeFormatter.ofPattern("EEEE dd/MM/yyyy", Locale.forLanguageTag("es-PE"));
    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("HH:mm");

    // Valor para el formulario de solicitud: "idHorario|fecha"
    public String getClave() {
        return idHorario + "|" + fecha;
    }

    // Ej.: "Lunes 30/11/2026"
    public String getFechaTexto() {
        String texto = fecha.format(FECHA);
        return Character.toUpperCase(texto.charAt(0)) + texto.substring(1);
    }

    // Ej.: "08:00 – 10:00"
    public String getHorarioTexto() {
        return horaInicio.format(HORA) + " – " + horaFin.format(HORA);
    }

    // Duración de la clase en minutos (una clase reprogramada dura lo mismo)
    public long getDuracionMinutos() {
        return Duration.between(horaInicio, horaFin).toMinutes();
    }

    public boolean isHoy() {
        return fecha.equals(LocalDate.now());
    }
}
