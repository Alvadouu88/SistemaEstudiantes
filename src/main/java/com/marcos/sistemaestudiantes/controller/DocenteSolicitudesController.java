package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.service.ClaseService;
import com.marcos.sistemaestudiantes.service.SeccionService;
import com.marcos.sistemaestudiantes.service.SolicitudReprogramacionService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

/**
 * Docente: reprogramaciones (sección del sidebar). Elige el curso/sección,
 * solicita mover una clase o una evaluación y ve el historial de sus solicitudes.
 */
@Controller
@RequestMapping("/mis-solicitudes")
public class DocenteSolicitudesController {

    private static final String ACCESO_DENEGADO = "redirect:/inicio?error=acceso_denegado";

    private final SolicitudReprogramacionService solicitudService;
    private final UsuarioSecurityService usuarioService;
    private final SeccionService seccionService;
    private final ClaseService claseService;

    public DocenteSolicitudesController(SolicitudReprogramacionService solicitudService,
                                        UsuarioSecurityService usuarioService,
                                        SeccionService seccionService,
                                        ClaseService claseService) {
        this.solicitudService = solicitudService;
        this.usuarioService = usuarioService;
        this.seccionService = seccionService;
        this.claseService = claseService;
    }

    // ==========================================
    // 1. SELECCIÓN DE CURSO, FORMULARIOS E HISTORIAL
    // ==========================================
    @GetMapping
    public String listar(
            @RequestParam(name = "seccion", required = false) Long idSeccion,
            @RequestParam(name = "evaluacion", required = false) Long idEvaluacionSeleccionada,
            Authentication authentication,
            Model model) {
        Usuario usuario = usuarioService.obtenerUsuario(authentication.getName());
        List<Seccion> secciones = usuario.getDocente() == null ? List.of()
                : seccionService.listarAbiertasDelDocente(usuario.getDocente().getId());

        Seccion seccion = null;
        if (idSeccion != null) {
            seccion = secciones.stream().filter(s -> s.getId().equals(idSeccion)).findFirst().orElse(null);
            if (seccion == null) {
                return ACCESO_DENEGADO;
            }
            model.addAttribute("clases", claseService.clasesReprogramables(idSeccion));
            model.addAttribute("evaluaciones", solicitudService.evaluacionesReprogramables(idSeccion));
            model.addAttribute("evaluacionSeleccionada", idEvaluacionSeleccionada);
        }

        model.addAttribute("secciones", secciones);
        model.addAttribute("seccionSeleccionada", seccion);
        model.addAttribute("solicitudes", solicitudService.listarDelUsuario(usuario.getId()));
        model.addAttribute("hoy", LocalDate.now());
        return "docente/solicitudes";
    }

    // ==========================================
    // 2. SOLICITAR REPROGRAMACIÓN DE UNA CLASE (solo hora de inicio)
    // ==========================================
    @PostMapping("/clase")
    public String solicitarClase(
            @RequestParam("seccion") Long idSeccion,
            @RequestParam(name = "clase", required = false) String clave,
            @RequestParam(name = "fechaNueva", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fechaNueva,
            @RequestParam(name = "horaInicio", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.TIME) LocalTime horaInicio,
            @RequestParam(name = "motivo", required = false) String motivo,
            Authentication authentication,
            RedirectAttributes redirectAttributes) {
        Usuario usuario = usuarioService.obtenerUsuario(authentication.getName());
        if (!esSeccionDelDocente(idSeccion, usuario)) {
            return ACCESO_DENEGADO;
        }

        try {
            // La clase llega como "idHorario|fecha"
            if (clave == null || !clave.contains("|")) {
                throw new IllegalArgumentException("Selecciona la clase que quieres reprogramar.");
            }
            String[] partes = clave.split("\\|");
            solicitudService.solicitarClase(idSeccion, Long.parseLong(partes[0]), LocalDate.parse(partes[1]),
                    fechaNueva, horaInicio, motivo, usuario);
            redirectAttributes.addFlashAttribute("exito", "Solicitud enviada. La administración la revisará.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idSeccion);
    }

    // ==========================================
    // 3. SOLICITAR REPROGRAMACIÓN DE UNA EVALUACIÓN
    // ==========================================
    @PostMapping("/evaluacion")
    public String solicitarEvaluacion(
            @RequestParam("seccion") Long idSeccion,
            @RequestParam(name = "evaluacion", required = false) Long idEvaluacion,
            @RequestParam(name = "fechaNueva", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fechaNueva,
            @RequestParam(name = "motivo", required = false) String motivo,
            Authentication authentication,
            RedirectAttributes redirectAttributes) {
        Usuario usuario = usuarioService.obtenerUsuario(authentication.getName());
        if (!esSeccionDelDocente(idSeccion, usuario)) {
            return ACCESO_DENEGADO;
        }

        try {
            if (idEvaluacion == null) {
                throw new IllegalArgumentException("Selecciona la evaluación que quieres reprogramar.");
            }
            solicitudService.solicitarEvaluacion(idSeccion, idEvaluacion, fechaNueva, motivo, usuario);
            redirectAttributes.addFlashAttribute("exito", "Solicitud enviada. La administración la revisará.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idSeccion);
    }

    // Métodos auxiliares privados

    // SEGURIDAD: la sección debe pertenecer al docente que inició sesión
    private boolean esSeccionDelDocente(Long idSeccion, Usuario usuario) {
        Seccion seccion = seccionService.obtenerPorId(idSeccion);
        return usuario.getDocente() != null && seccion.getDocente().getId().equals(usuario.getDocente().getId());
    }

    private String redirigir(Long idSeccion) {
        return "redirect:/mis-solicitudes?seccion=" + idSeccion;
    }
}
