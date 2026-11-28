package com.marcos.sistemaestudiantes.service;

import java.sql.SQLException;

/**
 * Extrae el mensaje de las reglas de negocio de la BD (RAISE EXCEPTION y
 * restricciones) para mostrarlo al usuario.
 */
public final class MensajeErrorBd {

    private static final String MENSAJE_GENERICO = "No se pudo completar la operación en la base de datos.";

    private MensajeErrorBd() {
    }

    public static String de(Throwable error) {
        Throwable actual = error;
        while (actual != null) {
            if (actual instanceof SQLException sql && sql.getMessage() != null) {
                return limpiar(sql.getMessage());
            }
            actual = actual.getCause();
        }
        return MENSAJE_GENERICO;
    }

    public static IllegalArgumentException comoExcepcion(Throwable error) {
        return new IllegalArgumentException(de(error), error);
    }

    // El driver devuelve "ERROR: <mensaje>\n  Where: ..."; nos quedamos con el mensaje
    private static String limpiar(String mensaje) {
        String primeraLinea = mensaje.lines().findFirst().orElse(mensaje).trim();
        int separador = primeraLinea.indexOf(": ");
        if (primeraLinea.startsWith("ERROR") && separador > 0) {
            primeraLinea = primeraLinea.substring(separador + 2);
        }
        return primeraLinea.isBlank() ? MENSAJE_GENERICO : primeraLinea;
    }
}
