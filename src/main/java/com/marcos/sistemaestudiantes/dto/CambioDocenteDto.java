package com.marcos.sistemaestudiantes.dto;

import java.time.LocalDateTime;

public record CambioDocenteDto(
        LocalDateTime fecha,
        String docenteAnterior,
        String docenteNuevo,
        String motivo,
        String usuario
) {}
