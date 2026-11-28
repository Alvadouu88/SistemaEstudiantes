package com.marcos.sistemaestudiantes.dto;

import jakarta.validation.constraints.Size;

// Comentario al aprobar o rechazar una solicitud de reprogramación
public record ComentarioRequestDto(
        @Size(max = 250, message = "El comentario no debe superar los 250 caracteres.")
        String comentario
) {}
