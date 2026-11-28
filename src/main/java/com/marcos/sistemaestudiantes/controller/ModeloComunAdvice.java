package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.service.SolicitudReprogramacionService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ModelAttribute;

/**
 * Datos comunes para los sidebars: cantidad de solicitudes pendientes (solo administrador).
 */
@ControllerAdvice
public class ModeloComunAdvice {

    private final SolicitudReprogramacionService solicitudService;

    public ModeloComunAdvice(SolicitudReprogramacionService solicitudService) {
        this.solicitudService = solicitudService;
    }

    @ModelAttribute("solicitudesPendientes")
    public Long solicitudesPendientes(HttpServletRequest request) {
        // La API REST no usa sidebar
        if (request.getRequestURI().startsWith(request.getContextPath() + "/api/")) {
            return 0L;
        }
        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        boolean esAdmin = auth != null && auth.getAuthorities().stream()
                .anyMatch(a -> "ROLE_ADMINISTRADOR".equals(a.getAuthority()));
        return esAdmin ? solicitudService.contarPendientes() : 0L;
    }
}
