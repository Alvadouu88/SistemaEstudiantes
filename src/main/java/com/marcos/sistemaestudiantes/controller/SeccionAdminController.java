package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.SeccionResumenDto;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.service.CalificacionService;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.EvaluacionService;
import com.marcos.sistemaestudiantes.service.SeccionService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.util.List;
import java.util.Map;

/**
 * Administración de secciones: cambio de docente y corrección de notas.
 */
@Controller
@RequestMapping("/secciones")
public class SeccionAdminController {

    private final SeccionService seccionService;
    private final EvaluacionCursoService evaluacionCursoService;
    private final EvaluacionService evaluacionService;
    private final CalificacionService calificacionService;
    private final UsuarioSecurityService usuarioService;

    public SeccionAdminController(SeccionService seccionService,
                                  EvaluacionCursoService evaluacionCursoService,
                                  EvaluacionService evaluacionService,
                                  CalificacionService calificacionService,
                                  UsuarioSecurityService usuarioService) {
        this.seccionService = seccionService;
        this.evaluacionCursoService = evaluacionCursoService;
        this.evaluacionService = evaluacionService;
        this.calificacionService = calificacionService;
        this.usuarioService = usuarioService;
    }

    /**
     * Sin curso: tarjetas con los cursos que tienen secciones en el periodo (por defecto, el que está en curso).
     * Con curso: listado de sus secciones.
     */
    @GetMapping
    public String listar(
            @RequestParam(name = "periodo", required = false) Long idPeriodo,
            @RequestParam(name = "planCurso", required = false) Long idPlanCurso,
            Model model) {
        List<PeriodoAcademico> periodos = evaluacionCursoService.listarPeriodos();
        Long periodoSeleccionado = idPeriodo != null ? idPeriodo : evaluacionCursoService.periodoPorDefecto();

        model.addAttribute("periodos", periodos);
        model.addAttribute("periodoSeleccionado", periodoSeleccionado);

        if (idPlanCurso == null || periodoSeleccionado == null) {
            model.addAttribute("cursos", periodoSeleccionado == null ? List.of() : seccionService.listarCursosConSecciones(periodoSeleccionado));
            return "secciones/cursos";
        }

        List<SeccionResumenDto> secciones = seccionService.listarPorPeriodoYCurso(periodoSeleccionado, idPlanCurso);
        model.addAttribute("planCursoSeleccionado", idPlanCurso);
        model.addAttribute("secciones", secciones);
        model.addAttribute("docentes", seccionService.listarDocentesActivos());
        return "secciones/secciones";
    }

    @PostMapping("/{id}/cambiar-docente")
    public String cambiarDocente(
            @PathVariable Long id,
            @RequestParam("periodo") Long idPeriodo,
            @RequestParam(name = "planCurso", required = false) Long idPlanCurso,
            @RequestParam("docente") Long idDocente,
            @RequestParam(name = "motivo", required = false) String motivo,
            Authentication authentication,
            RedirectAttributes redirectAttributes) {

        try {
            seccionService.cambiarDocente(id, idDocente, motivo, usuarioService.obtenerUsuario(authentication.getName()));
            redirectAttributes.addFlashAttribute("exito", "El docente de la sección fue cambiado correctamente.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/secciones?periodo=" + idPeriodo + (idPlanCurso == null ? "" : "&planCurso=" + idPlanCurso);
    }

    @GetMapping("/{id}/calificaciones")
    public String verCalificaciones(@PathVariable Long id, Model model) {
        Seccion seccion = seccionService.obtenerPorId(id);

        model.addAttribute("seccion", seccion);
        model.addAttribute("alumnos", calificacionService.listarAlumnos(id));
        model.addAttribute("evaluaciones", evaluacionService.listarPorSeccion(id));
        model.addAttribute("notasMap", calificacionService.mapaNotas(id));
        model.addAttribute("auditoria", calificacionService.listarAuditoria(id));
        model.addAttribute("historialDocentes", seccionService.listarHistorialDocentes(id));

        return "secciones/calificaciones";
    }

    @PostMapping("/{id}/calificaciones/guardar")
    public String guardarCalificaciones(
            @PathVariable Long id,
            @RequestParam Map<String, String> formData,
            @RequestParam(name = "motivo", required = false) String motivo,
            Authentication authentication,
            RedirectAttributes redirectAttributes) {

        try {
            int cambios = calificacionService.corregirComoAdmin(id, formData, usuarioService.obtenerUsuario(authentication.getName()), motivo);
            redirectAttributes.addFlashAttribute("exito",
                    cambios == 0 ? "No había notas modificadas." : cambios + " nota(s) corregida(s). El cambio quedó registrado en la auditoría.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/secciones/" + id + "/calificaciones";
    }
}
