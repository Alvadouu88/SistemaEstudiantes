package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.ClaseProgramadaDto;
import com.marcos.sistemaestudiantes.dto.EvaluacionSeccionDto;
import com.marcos.sistemaestudiantes.model.*;
import com.marcos.sistemaestudiantes.repository.*;
import com.marcos.sistemaestudiantes.service.*;
import org.springframework.dao.DataAccessException;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;

@Controller
@RequestMapping("/mis-secciones")
public class SeccionDocenteController {

    private static final String ACCESO_DENEGADO = "redirect:/inicio?error=acceso_denegado";

    private final SeccionRepository seccionRepository;
    private final UsuarioRepository usuarioRepository;
    private final DetalleMatriculaRepository detalleMatriculaRepository;
    private final SesionClaseRepository sesionClaseRepository;
    private final AsistenciaRepository asistenciaRepository;
    private final CalificacionService calificacionService;
    private final EvaluacionService evaluacionService;
    private final ClaseService claseService;
    private final SolicitudReprogramacionService solicitudService;

    public SeccionDocenteController(SeccionRepository seccionRepository,
                                    UsuarioRepository usuarioRepository,
                                    DetalleMatriculaRepository detalleMatriculaRepository,
                                    SesionClaseRepository sesionClaseRepository,
                                    AsistenciaRepository asistenciaRepository,
                                    CalificacionService calificacionService,
                                    EvaluacionService evaluacionService,
                                    ClaseService claseService,
                                    SolicitudReprogramacionService solicitudService) {
        this.seccionRepository = seccionRepository;
        this.usuarioRepository = usuarioRepository;
        this.detalleMatriculaRepository = detalleMatriculaRepository;
        this.sesionClaseRepository = sesionClaseRepository;
        this.asistenciaRepository = asistenciaRepository;
        this.calificacionService = calificacionService;
        this.evaluacionService = evaluacionService;
        this.claseService = claseService;
        this.solicitudService = solicitudService;
    }

    // ==========================================
    // 1. RESUMEN GENERAL DE LA SECCIÓN
    // ==========================================
    @GetMapping("/{id}")
    public String verResumenSeccion(@PathVariable("id") Long idSeccion, Authentication authentication, Model model) {
        Usuario usuario = usuarioActual(authentication);

        if (usuario.getDocente() == null) {
            return "redirect:/inicio?error=no_es_docente";
        }

        Seccion seccion = seccionDelDocente(idSeccion, usuario);
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        model.addAttribute("seccion", seccion);
        model.addAttribute("proximaClase", claseService.proximaClase(idSeccion).orElse(null));
        model.addAttribute("evaluaciones", evaluacionService.listarPorSeccion(idSeccion));

        return "seccion/resumen";
    }

    // ==========================================
    // 2. LISTA DE ALUMNOS MATRICULADOS
    // ==========================================
    @GetMapping("/{id}/alumnos")
    public String verAlumnosMatriculados(@PathVariable("id") Long idSeccion, Authentication authentication, Model model) {
        Seccion seccion = seccionDelDocente(idSeccion, usuarioActual(authentication));
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        model.addAttribute("seccion", seccion);
        model.addAttribute("alumnos", detalleMatriculaRepository.findBySeccion_IdAndEstado(idSeccion, "INSCRITO"));

        return "seccion/alumnos";
    }

    // ==========================================
    // 3. PANEL DE ASISTENCIA (clase en curso, próxima clase e historial)
    // ==========================================
    @GetMapping("/{id}/asistencia")
    public String verControlAsistencia(@PathVariable("id") Long idSeccion, Authentication authentication, Model model) {
        Seccion seccion = seccionDelDocente(idSeccion, usuarioActual(authentication));
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        model.addAttribute("seccion", seccion);
        model.addAttribute("claseEnCurso", claseService.claseEnCurso(idSeccion).orElse(null));
        model.addAttribute("proximaClase", claseService.proximaClase(idSeccion).orElse(null));
        model.addAttribute("historial", sesionClaseRepository.findBySeccion_IdOrderByFechaDesc(idSeccion));
        model.addAttribute("fechaHoy", LocalDate.now());

        return "seccion/asistencia";
    }

    // ==========================================
    // 4. ABRIR NUEVA SESIÓN DE CLASE
    // ==========================================
    @PostMapping("/{id}/asistencia/abrir")
    public String abrirAsistencia(
            @PathVariable("id") Long idSeccion,
            @RequestParam(value = "tema", required = false) String tema,
            Authentication authentication,
            RedirectAttributes redirectAttributes
    ) {
        Usuario usuario = usuarioActual(authentication);
        Seccion seccion = seccionDelDocente(idSeccion, usuario);
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        // La sesión se abre para la clase que se dicta ahora (incluye clases reprogramadas)
        Optional<ClaseProgramadaDto> clase = claseService.claseEnCurso(idSeccion);
        if (clase.isEmpty()) {
            redirectAttributes.addFlashAttribute("error", "No hay una clase en curso en este momento.");
            return "redirect:/mis-secciones/" + idSeccion + "/asistencia";
        }

        try {
            sesionClaseRepository.abrirAsistencia(idSeccion, clase.get().idHorario(), LocalDate.now(), tema, usuario.getId());
            redirectAttributes.addFlashAttribute("exito", "Sesión de clase abierta. Todos los alumnos inician como presentes.");
        } catch (DataAccessException e) {
            redirectAttributes.addFlashAttribute("error", MensajeErrorBd.de(e));
        }
        return "redirect:/mis-secciones/" + idSeccion + "/asistencia";
    }

    // ==========================================
    // 5. VER DETALLE DE UNA SESIÓN Y PASAR LISTA
    // ==========================================
    @GetMapping("/{id}/asistencia/sesion/{idSesion}")
    public String verDetalleSesion(
            @PathVariable("id") Long idSeccion,
            @PathVariable("idSesion") Long idSesion,
            Authentication authentication,
            Model model
    ) {
        Seccion seccion = seccionDelDocente(idSeccion, usuarioActual(authentication));
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        SesionClase sesion = sesionClaseRepository.findById(idSesion)
                .orElseThrow(() -> new IllegalArgumentException("Sesión no encontrada"));

        model.addAttribute("seccion", seccion);
        model.addAttribute("sesion", sesion);
        model.addAttribute("listaAsistencia", asistenciaRepository
                .findBySesion_IdOrderByDetalleMatricula_Matricula_EstudiantePlan_Estudiante_ApellidosAsc(idSesion));

        return "seccion/asistencia-detalle";
    }

    // ==========================================
    // 6. GUARDAR CAMBIOS Y CERRAR SESIÓN
    // ==========================================
    @PostMapping("/{id}/asistencia/sesion/{idSesion}/guardar")
    public String guardarAsistenciaYCerrar(
            @PathVariable("id") Long idSeccion,
            @PathVariable("idSesion") Long idSesion,
            @RequestParam Map<String, String> formData,
            Authentication authentication,
            RedirectAttributes redirectAttributes
    ) {
        Usuario usuario = usuarioActual(authentication);
        Seccion seccion = seccionDelDocente(idSeccion, usuario);
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        SesionClase sesion = sesionClaseRepository.findById(idSesion).orElseThrow();

        if ("CERRADA".equals(sesion.getEstado())) {
            redirectAttributes.addFlashAttribute("error", "La sesión ya estaba cerrada.");
            return "redirect:/mis-secciones/" + idSeccion + "/asistencia";
        }

        for (Map.Entry<String, String> entry : formData.entrySet()) {
            if (entry.getKey().startsWith("asistio_")) {
                Long idAsistencia = Long.parseLong(entry.getKey().replace("asistio_", ""));
                Boolean asistio = Boolean.parseBoolean(entry.getValue());

                asistenciaRepository.findById(idAsistencia).ifPresent(asistencia -> {
                    asistencia.setAsistio(asistio);
                    asistenciaRepository.save(asistencia);
                });
            }
        }
        asistenciaRepository.flush();

        try {
            sesionClaseRepository.cerrarAsistencia(idSesion, usuario.getId());
            redirectAttributes.addFlashAttribute("exito", "Asistencia guardada y sesión cerrada.");
        } catch (DataAccessException e) {
            redirectAttributes.addFlashAttribute("error", MensajeErrorBd.de(e));
        }

        return "redirect:/mis-secciones/" + idSeccion + "/asistencia";
    }

    // ==========================================
    // 7. VER REGISTRO DE CALIFICACIONES
    // ==========================================
    @GetMapping("/{id}/calificaciones")
    public String verCalificaciones(@PathVariable("id") Long idSeccion, Authentication authentication, Model model) {
        Seccion seccion = seccionDelDocente(idSeccion, usuarioActual(authentication));
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        model.addAttribute("seccion", seccion);
        model.addAttribute("alumnos", calificacionService.listarAlumnos(idSeccion));
        model.addAttribute("evaluaciones", evaluacionService.listarPorSeccion(idSeccion));
        model.addAttribute("notasMap", calificacionService.mapaNotas(idSeccion));

        return "seccion/calificaciones";
    }

    // ==========================================
    // 8. GUARDAR CALIFICACIONES (solo dentro del plazo)
    // ==========================================
    @PostMapping("/{id}/calificaciones/guardar")
    public String guardarCalificaciones(
            @PathVariable("id") Long idSeccion,
            @RequestParam Map<String, String> formData,
            @RequestParam(name = "motivo", required = false) String motivo,
            Authentication authentication,
            RedirectAttributes redirectAttributes
    ) {
        Usuario usuario = usuarioActual(authentication);
        Seccion seccion = seccionDelDocente(idSeccion, usuario);
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        try {
            int cambios = calificacionService.guardarComoDocente(idSeccion, formData, usuario, motivo);
            redirectAttributes.addFlashAttribute("exito",
                    cambios == 0 ? "No había notas nuevas que guardar." : cambios + " nota(s) guardada(s) correctamente.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }

        return "redirect:/mis-secciones/" + idSeccion + "/calificaciones";
    }

    // ==========================================
    // 9. EVALUACIONES DE LA SECCIÓN Y SUS FECHAS
    // ==========================================
    @GetMapping("/{id}/evaluaciones")
    public String verEvaluaciones(@PathVariable("id") Long idSeccion, Authentication authentication, Model model) {
        Seccion seccion = seccionDelDocente(idSeccion, usuarioActual(authentication));
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        model.addAttribute("seccion", seccion);
        model.addAttribute("evaluaciones", evaluacionService.listarPorSeccion(idSeccion));

        return "seccion/evaluaciones";
    }

    // ==========================================
    // 10. SOLICITUDES DE REPROGRAMACIÓN (clase o evaluación)
    // ==========================================
    @GetMapping("/{id}/reprogramaciones")
    public String verReprogramaciones(
            @PathVariable("id") Long idSeccion,
            @RequestParam(name = "evaluacion", required = false) Long idEvaluacionSeleccionada,
            Authentication authentication,
            Model model) {
        Seccion seccion = seccionDelDocente(idSeccion, usuarioActual(authentication));
        if (seccion == null) {
            return ACCESO_DENEGADO;
        }

        // Evaluaciones sin notas (con notas ya no se pueden reprogramar)
        Set<Long> conNotas = calificacionService.mapaNotas(idSeccion).values().stream()
                .flatMap(notas -> notas.keySet().stream())
                .collect(Collectors.toSet());
        List<EvaluacionSeccionDto> evaluaciones = evaluacionService.listarPorSeccion(idSeccion).stream()
                .filter(e -> !conNotas.contains(e.id()))
                .toList();

        model.addAttribute("seccion", seccion);
        model.addAttribute("clases", claseService.clasesReprogramables(idSeccion));
        model.addAttribute("evaluaciones", evaluaciones);
        model.addAttribute("evaluacionSeleccionada", idEvaluacionSeleccionada);
        model.addAttribute("solicitudes", solicitudService.listarPorSeccion(idSeccion));
        model.addAttribute("hoy", LocalDate.now());

        return "seccion/reprogramaciones";
    }

    @PostMapping("/{id}/reprogramaciones/clase")
    public String solicitarReprogramacionClase(
            @PathVariable("id") Long idSeccion,
            @RequestParam(name = "clase", required = false) String clave,
            @RequestParam(name = "fechaNueva", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fechaNueva,
            @RequestParam(name = "horaInicio", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.TIME) LocalTime horaInicio,
            @RequestParam(name = "horaFin", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.TIME) LocalTime horaFin,
            @RequestParam(name = "motivo", required = false) String motivo,
            Authentication authentication,
            RedirectAttributes redirectAttributes) {
        Usuario usuario = usuarioActual(authentication);
        if (seccionDelDocente(idSeccion, usuario) == null) {
            return ACCESO_DENEGADO;
        }

        try {
            // La clase llega como "idHorario|fecha"
            if (clave == null || !clave.contains("|")) {
                throw new IllegalArgumentException("Selecciona la clase que quieres reprogramar.");
            }
            String[] partes = clave.split("\\|");
            solicitudService.solicitarClase(idSeccion, Long.parseLong(partes[0]), LocalDate.parse(partes[1]),
                    fechaNueva, horaInicio, horaFin, motivo, usuario);
            redirectAttributes.addFlashAttribute("exito", "Solicitud enviada. La administración la revisará.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/mis-secciones/" + idSeccion + "/reprogramaciones";
    }

    @PostMapping("/{id}/reprogramaciones/evaluacion")
    public String solicitarReprogramacionEvaluacion(
            @PathVariable("id") Long idSeccion,
            @RequestParam(name = "evaluacion", required = false) Long idEvaluacion,
            @RequestParam(name = "fechaNueva", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate fechaNueva,
            @RequestParam(name = "motivo", required = false) String motivo,
            Authentication authentication,
            RedirectAttributes redirectAttributes) {
        Usuario usuario = usuarioActual(authentication);
        if (seccionDelDocente(idSeccion, usuario) == null) {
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
        return "redirect:/mis-secciones/" + idSeccion + "/reprogramaciones";
    }

    // Métodos auxiliares privados
    private Usuario usuarioActual(Authentication authentication) {
        return usuarioRepository.findByNombreUsuario(authentication.getName())
                .orElseThrow(() -> new IllegalArgumentException("Usuario no encontrado"));
    }

    // SEGURIDAD: la sección debe pertenecer al docente que inició sesión
    private Seccion seccionDelDocente(Long idSeccion, Usuario usuario) {
        Seccion seccion = seccionRepository.findById(idSeccion)
                .orElseThrow(() -> new IllegalArgumentException("Sección no encontrada"));

        if (usuario.getDocente() == null || !seccion.getDocente().getId().equals(usuario.getDocente().getId())) {
            return null;
        }
        return seccion;
    }
}
