package com.marcos.sistemaestudiantes.dto;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.TextStyle;
import java.util.List;
import java.util.Locale;

/**
 * Un día del calendario semanal del docente con sus clases.
 * {@code evaluacionesSinClase}: evaluaciones de ese día que no coinciden con una clase.
 */
public record CalendarioDiaDto(
        LocalDate fecha,
        List<ClaseCalendarioDto> clases,
        List<String> evaluacionesSinClase
) {
    private static final Locale ES = Locale.forLanguageTag("es-PE");
    private static final DateTimeFormatter DIA_MES = DateTimeFormatter.ofPattern("dd/MM");

    // Ej.: "Lunes"
    public String getNombre() {
        String nombre = fecha.getDayOfWeek().getDisplayName(TextStyle.FULL, ES);
        return Character.toUpperCase(nombre.charAt(0)) + nombre.substring(1);
    }

    // Ej.: "Lun"
    public String getNombreCorto() {
        return getNombre().substring(0, 3);
    }

    // Ej.: "30/11"
    public String getFechaTexto() {
        return fecha.format(DIA_MES);
    }

    public boolean isHoy() {
        return fecha.equals(LocalDate.now());
    }
}
