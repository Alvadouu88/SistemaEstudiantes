package com.marcos.sistemaestudiantes.controller.api;

import com.marcos.sistemaestudiantes.dto.ErrorApiDto;
import com.marcos.sistemaestudiantes.service.MensajeErrorBd;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

import java.time.OffsetDateTime;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

/**
 * Errores de la API REST en JSON (ErrorApiDto), con los mismos mensajes en español
 * que muestran las pantallas.
 */
@RestControllerAdvice(basePackages = "com.marcos.sistemaestudiantes.controller.api")
public class ApiExceptionHandler {

    // Validación de @Valid @RequestBody: un mensaje por campo
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ErrorApiDto> validacion(MethodArgumentNotValidException e, HttpServletRequest request) {
        Map<String, String> errores = new LinkedHashMap<>();
        for (FieldError campo : e.getBindingResult().getFieldErrors()) {
            errores.putIfAbsent(campo.getField(), campo.getDefaultMessage());
        }
        return respuesta(HttpStatus.BAD_REQUEST, "Los datos enviados no son válidos.", request, errores);
    }

    // Errores de negocio: "No se encontró…" → 404, "Ya existe…" → 409, el resto → 400
    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<ErrorApiDto> negocio(IllegalArgumentException e, HttpServletRequest request) {
        String mensaje = e.getMessage() == null ? "Solicitud no válida." : e.getMessage();
        String texto = mensaje.toLowerCase(Locale.ROOT);

        HttpStatus estado = HttpStatus.BAD_REQUEST;
        if (texto.startsWith("no se encontró") || texto.contains("no existe") || texto.contains("no encontrad")) {
            estado = HttpStatus.NOT_FOUND;
        } else if (texto.startsWith("ya existe")) {
            estado = HttpStatus.CONFLICT;
        }
        return respuesta(estado, mensaje, request, Map.of());
    }

    // Recurso de otro docente (la sección no le pertenece)
    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<ErrorApiDto> accesoDenegado(AccessDeniedException e, HttpServletRequest request) {
        return respuesta(HttpStatus.FORBIDDEN, e.getMessage(), request, Map.of());
    }

    // Reglas de la BD (triggers / constraints) que no pasaron por un service
    @ExceptionHandler(DataAccessException.class)
    public ResponseEntity<ErrorApiDto> baseDatos(DataAccessException e, HttpServletRequest request) {
        return respuesta(HttpStatus.BAD_REQUEST, MensajeErrorBd.de(e), request, Map.of());
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ErrorApiDto> jsonInvalido(HttpMessageNotReadableException e, HttpServletRequest request) {
        return respuesta(HttpStatus.BAD_REQUEST,
                "El cuerpo de la petición no es un JSON válido o tiene un formato incorrecto (fechas: yyyy-MM-dd, horas: HH:mm).",
                request, Map.of());
    }

    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ResponseEntity<ErrorApiDto> parametroInvalido(MethodArgumentTypeMismatchException e, HttpServletRequest request) {
        return respuesta(HttpStatus.BAD_REQUEST, "El parámetro “" + e.getName() + "” no tiene un valor válido.", request, Map.of());
    }

    // Método auxiliar privado
    private ResponseEntity<ErrorApiDto> respuesta(HttpStatus estado, String mensaje, HttpServletRequest request,
                                                  Map<String, String> errores) {
        return ResponseEntity.status(estado).body(new ErrorApiDto(
                OffsetDateTime.now(),
                estado.value(),
                switch (estado) {
                    case NOT_FOUND -> "No encontrado";
                    case CONFLICT -> "Conflicto";
                    case FORBIDDEN -> "Acceso denegado";
                    default -> "Solicitud incorrecta";
                },
                mensaje,
                request.getRequestURI(),
                errores));
    }
}
