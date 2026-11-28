package com.marcos.sistemaestudiantes.dto;

import org.springframework.data.domain.Page;

import java.util.List;

// Página de resultados de la API REST (evita exponer la estructura interna de Page)
public record PaginaDto<T>(
        List<T> contenido,
        int pagina,
        int tamanio,
        long totalElementos,
        int totalPaginas
) {
    public static <T> PaginaDto<T> de(Page<T> page) {
        return new PaginaDto<>(page.getContent(), page.getNumber(), page.getSize(),
                page.getTotalElements(), page.getTotalPages());
    }
}
