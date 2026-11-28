package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.EvaluacionCursoRequestDto;
import com.marcos.sistemaestudiantes.dto.EvaluacionCursoResponseDto;
import com.marcos.sistemaestudiantes.dto.PlanCursoResponseDto;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.service.CursoService;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.MallaService;
import jakarta.validation.Valid;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.math.BigDecimal;
import java.util.List;

/**
 * Esquema de evaluaciones de un curso por periodo. Se abre desde el botón
 * "Evaluaciones" de la lista de cursos.
 */
@Controller
@RequestMapping("/cursos/{idCurso}/evaluaciones")
public class EvaluacionCursoController {

    private static final BigDecimal CIEN = BigDecimal.valueOf(100);

    private final EvaluacionCursoService evaluacionCursoService;
    private final MallaService mallaService;
    private final CursoService cursoService;

    public EvaluacionCursoController(EvaluacionCursoService evaluacionCursoService,
                                     MallaService mallaService,
                                     CursoService cursoService) {
        this.evaluacionCursoService = evaluacionCursoService;
        this.mallaService = mallaService;
        this.cursoService = cursoService;
    }

    @GetMapping
    public String listar(
            @PathVariable Long idCurso,
            @RequestParam(name = "planCurso", required = false) Long idPlanCurso,
            @RequestParam(name = "periodo", required = false) Long idPeriodo,
            Model model) {

        // El curso puede estar en uno o varios planes de estudio
        List<PlanCursoResponseDto> planesCurso = mallaService.listarPlanesDelCurso(idCurso);
        List<PeriodoAcademico> periodos = evaluacionCursoService.listarPeriodos();

        PlanCursoResponseDto curso = planesCurso.stream()
                .filter(pc -> pc.id().equals(idPlanCurso))
                .findFirst()
                .orElse(planesCurso.isEmpty() ? null : planesCurso.get(0));
        Long periodoSeleccionado = idPeriodo != null ? idPeriodo
                : periodos.stream().findFirst().map(PeriodoAcademico::getId).orElse(null);

        List<EvaluacionCursoResponseDto> evaluaciones = (curso == null || periodoSeleccionado == null)
                ? List.of()
                : evaluacionCursoService.listar(curso.id(), periodoSeleccionado);
        BigDecimal sumaPesos = evaluacionCursoService.sumaPesos(evaluaciones);

        model.addAttribute("cursoCatalogo", cursoService.buscarPorId(idCurso));
        model.addAttribute("planesCurso", planesCurso);
        model.addAttribute("periodos", periodos);
        model.addAttribute("curso", curso);
        model.addAttribute("cursoSeleccionado", curso == null ? null : curso.id());
        model.addAttribute("periodoSeleccionado", periodoSeleccionado);
        model.addAttribute("evaluaciones", evaluaciones);
        model.addAttribute("sumaPesos", sumaPesos);
        model.addAttribute("esquemaCompleto", sumaPesos.compareTo(CIEN) == 0);
        // Solo se edita en periodos planificados; con 100% ya no se puede crear otra evaluación
        boolean periodoEditable = evaluacionCursoService.esPeriodoEditable(periodoSeleccionado);
        model.addAttribute("periodoEditable", periodoEditable);
        model.addAttribute("puedeAgregar", periodoEditable && sumaPesos.compareTo(CIEN) < 0);

        return "cursos/evaluaciones";
    }

    @PostMapping("/guardar")
    public String guardar(
            @PathVariable Long idCurso,
            @RequestParam(name = "id", required = false) Long id,
            @RequestParam("planCurso") Long idPlanCurso,
            @RequestParam("periodo") Long idPeriodo,
            @Valid @ModelAttribute EvaluacionCursoRequestDto dto,
            BindingResult bindingResult,
            RedirectAttributes redirectAttributes) {

        if (bindingResult.hasErrors()) {
            redirectAttributes.addFlashAttribute("error", bindingResult.getAllErrors().get(0).getDefaultMessage());
            return redirigir(idCurso, idPlanCurso, idPeriodo);
        }

        try {
            if (id == null) {
                evaluacionCursoService.crear(idPlanCurso, idPeriodo, dto);
                redirectAttributes.addFlashAttribute("exito", "Evaluación creada y asignada a las secciones del curso.");
            } else {
                evaluacionCursoService.actualizar(id, dto);
                redirectAttributes.addFlashAttribute("exito", "Evaluación actualizada correctamente.");
            }
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idCurso, idPlanCurso, idPeriodo);
    }

    @PostMapping("/{id}/eliminar")
    public String eliminar(
            @PathVariable Long idCurso,
            @PathVariable Long id,
            @RequestParam("planCurso") Long idPlanCurso,
            @RequestParam("periodo") Long idPeriodo,
            RedirectAttributes redirectAttributes) {

        try {
            evaluacionCursoService.eliminar(id);
            redirectAttributes.addFlashAttribute("exito", "La evaluación fue eliminada del esquema.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idCurso, idPlanCurso, idPeriodo);
    }

    @PostMapping("/clonar")
    public String clonar(
            @PathVariable Long idCurso,
            @RequestParam("planCurso") Long idPlanCurso,
            @RequestParam("periodo") Long idPeriodo,
            @RequestParam("periodoOrigen") Long idPeriodoOrigen,
            RedirectAttributes redirectAttributes) {

        try {
            int total = evaluacionCursoService.clonarDesdePeriodo(idPlanCurso, idPeriodoOrigen, idPeriodo);
            redirectAttributes.addFlashAttribute("exito", "Se copiaron " + total + " evaluación(es) del otro periodo.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idCurso, idPlanCurso, idPeriodo);
    }

    // Método auxiliar privado
    private String redirigir(Long idCurso, Long idPlanCurso, Long idPeriodo) {
        return "redirect:/cursos/" + idCurso + "/evaluaciones?planCurso=" + idPlanCurso + "&periodo=" + idPeriodo;
    }
}
