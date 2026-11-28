package com.marcos.sistemaestudiantes.dto;

import java.time.OffsetDateTime;
import java.util.Map;

/**
 * Respuesta de error de la API REST.
 * {@code errores}: mensaje por campo cuando falla la validación (vacío en otros casos).
 */
public record ErrorApiDto(
        OffsetDateTime fecha,
        int estado,
        String error,
        String mensaje,
        String ruta,
        Map<String, String> errores
) {}
