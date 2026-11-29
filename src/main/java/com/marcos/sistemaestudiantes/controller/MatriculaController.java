package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.MatriculaDetalleDto;
import com.marcos.sistemaestudiantes.dto.MatriculaRequestDto;
import com.marcos.sistemaestudiantes.dto.PeriodoResponseDto;
import com.marcos.sistemaestudiantes.dto.SeccionDisponibleDto;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.MallaService;
import com.marcos.sistemaestudiantes.service.MatriculaService;
import com.marcos.sistemaestudiantes.service.PeriodoAcademicoService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import jakarta.validation.Valid;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.util.List;

/**
 * Matrículas (administrador): lista por periodo, nueva matrícula y detalle donde
 * se inscriben o retiran cursos.
 */
@Controller
@RequestMapping("/matriculas")
public class MatriculaController {

    private final MatriculaService matriculaService;
    private final PeriodoAcademicoService periodoService;
    private final EvaluacionCursoService evaluacionCursoService;
    private final UsuarioSecurityService usuarioService;
    private final MallaService mallaService;

    public MatriculaController(MatriculaService matriculaService,
                               PeriodoAcademicoService periodoService,
                               EvaluacionCursoService evaluacionCursoService,
                               UsuarioSecurityService usuarioService,
                               MallaService mallaService) {
        this.matriculaService = matriculaService;
        this.periodoService = periodoService;
        this.evaluacionCursoService = evaluacionCursoService;
        this.usuarioService = usuarioService;
        this.mallaService = mallaService;
    }

    // ==========================================
    // 1. LISTA DE MATRÍCULAS DEL PERIODO
    // ==========================================
    @GetMapping
    public String listar(
            @RequestParam(name = "periodo", required = false) Long idPeriodo,
            @RequestParam(name = "q", required = false) String busqueda,
            Model model) {
        Long periodo = idPeriodo != null ? idPeriodo : evaluacionCursoService.periodoPorDefecto();

        List<PeriodoResponseDto> periodos = periodoService.listar();
        model.addAttribute("periodos", periodos);
        model.addAttribute("periodoActual", periodos.stream().filter(p -> p.id().equals(periodo)).findFirst().orElse(null));
        model.addAttribute("periodoSeleccionado", periodo);
        model.addAttribute("busqueda", busqueda);
        model.addAttribute("matriculas", periodo == null ? List.of() : matriculaService.listarPorPeriodo(periodo, busqueda));
        model.addAttribute("planesVigentes", mallaService.listarPlanes().stream()
                .filter(p -> "VIGENTE".equals(p.getEstado())).toList());
        model.addAttribute("estudiantesDisponibles", periodo == null ? List.of() : matriculaService.listarEstudiantesSinMatricula(periodo));
        return "matriculas/matriculas";
    }

    // El reporte anterior se reemplazó por la lista de matrículas
    @GetMapping("/reporte")
    public String verReporte() {
        return "redirect:/matriculas";
    }

    // ==========================================
    // 2. NUEVA MATRÍCULA
    // ==========================================
    @PostMapping("/guardar")
    public String crear(
            @Valid @ModelAttribute MatriculaRequestDto dto,
            BindingResult bindingResult,
            Authentication authentication,
            RedirectAttributes redirectAttributes) {
        if (bindingResult.hasErrors()) {
            redirectAttributes.addFlashAttribute("error", bindingResult.getAllErrors().get(0).getDefaultMessage());
            return "redirect:/matriculas" + (dto.idPeriodo() != null ? "?periodo=" + dto.idPeriodo() : "");
        }

        try {
            Long id = matriculaService.crear(dto, usuarioService.obtenerUsuario(authentication.getName()));
            redirectAttributes.addFlashAttribute("exito", "Matrícula registrada. Ahora inscribe los cursos del estudiante.");
            return "redirect:/matriculas/" + id;
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
            return "redirect:/matriculas?periodo=" + dto.idPeriodo();
        }
    }

    // ==========================================
    // 3. DETALLE: CURSOS INSCRITOS Y SECCIONES DISPONIBLES
    // ==========================================
    @GetMapping("/{id}")
    public String verDetalle(@PathVariable Long id, Model model) {
        MatriculaDetalleDto matricula = matriculaService.obtenerDetalle(id);
        List<SeccionDisponibleDto> disponibles = matricula.isEditable() && matricula.isMatriculaAbierta()
                ? matriculaService.listarSeccionesDisponibles(id) : List.of();

        model.addAttribute("matricula", matricula);
        model.addAttribute("disponibles", disponibles);
        model.addAttribute("ciclos", disponibles.stream().map(SeccionDisponibleDto::ciclo).distinct().sorted().toList());
        return "matriculas/detalle";
    }

    @PostMapping("/{id}/inscribir")
    public String inscribir(@PathVariable Long id, @RequestParam("seccion") Long idSeccion,
                            RedirectAttributes redirectAttributes) {
        try {
            matriculaService.inscribir(id, idSeccion);
            redirectAttributes.addFlashAttribute("exito", "Curso inscrito correctamente.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/matriculas/" + id;
    }

    @PostMapping("/{id}/inscripciones/{idDetalle}/retirar")
    public String retirar(@PathVariable Long id, @PathVariable Long idDetalle,
                          RedirectAttributes redirectAttributes) {
        try {
            String curso = matriculaService.retirar(id, idDetalle);
            redirectAttributes.addFlashAttribute("exito", "Se retiró el curso " + curso + ". El retiro conserva el cobro.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/matriculas/" + id;
    }

    @PostMapping("/{id}/confirmar")
    public String confirmar(@PathVariable Long id, RedirectAttributes redirectAttributes) {
        try {
            matriculaService.confirmar(id);
            redirectAttributes.addFlashAttribute("exito", "Matrícula confirmada.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/matriculas/" + id;
    }

    @PostMapping("/{id}/eliminar")
    public String eliminar(@PathVariable Long id, RedirectAttributes redirectAttributes) {
        try {
            Long idPeriodo = matriculaService.eliminar(id);
            redirectAttributes.addFlashAttribute("exito", "Matrícula eliminada.");
            return "redirect:/matriculas?periodo=" + idPeriodo;
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
            return "redirect:/matriculas/" + id;
        }
    }

    @PostMapping("/{id}/anular")
    public String anular(@PathVariable Long id, RedirectAttributes redirectAttributes) {
        try {
            matriculaService.anular(id);
            redirectAttributes.addFlashAttribute("exito", "Matrícula anulada.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/matriculas/" + id;
    }
}
