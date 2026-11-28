package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.PlanCursoNuevoRequestDto;
import com.marcos.sistemaestudiantes.dto.PlanCursoRequestDto;
import com.marcos.sistemaestudiantes.dto.PlanCursoResponseDto;
import com.marcos.sistemaestudiantes.model.PlanEstudio;
import com.marcos.sistemaestudiantes.service.MallaService;
import jakarta.validation.Valid;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.util.List;

@Controller
@RequestMapping("/malla")
public class MallaController {

    private final MallaService mallaService;

    public MallaController(MallaService mallaService) {
        this.mallaService = mallaService;
    }

    // Sin plan: tarjetas con todas las mallas. Con plan: sus cursos, con filtros.
    @GetMapping
    public String listar(@RequestParam(name = "plan", required = false) Long idPlan, Model model) {
        if (idPlan == null) {
            model.addAttribute("planes", mallaService.listarResumenPlanes());
            return "malla/planes";
        }

        PlanEstudio plan = mallaService.obtenerPlan(idPlan);
        List<PlanCursoResponseDto> cursos = mallaService.listarCursosDelPlan(idPlan);

        model.addAttribute("plan", plan);
        model.addAttribute("planSeleccionado", idPlan);
        model.addAttribute("cursos", cursos);
        model.addAttribute("ciclos", cursos.stream().map(PlanCursoResponseDto::ciclo).distinct().sorted().toList());
        model.addAttribute("cursosDisponibles", mallaService.listarCursosDisponibles(idPlan));

        return "malla/malla";
    }

    @PostMapping("/{id}/guardar")
    public String guardar(
            @PathVariable Long id,
            @RequestParam("plan") Long idPlan,
            @Valid @ModelAttribute PlanCursoRequestDto dto,
            BindingResult bindingResult,
            RedirectAttributes redirectAttributes) {

        if (bindingResult.hasErrors()) {
            redirectAttributes.addFlashAttribute("error", bindingResult.getAllErrors().get(0).getDefaultMessage());
            return redirigir(idPlan);
        }

        try {
            mallaService.actualizarConfiguracion(id, dto);
            redirectAttributes.addFlashAttribute("exito", "Configuración del curso actualizada correctamente.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idPlan);
    }

    @PostMapping("/{id}/prerrequisitos/agregar")
    public String agregarPrerrequisito(
            @PathVariable Long id,
            @RequestParam("plan") Long idPlan,
            @RequestParam("requisito") Long idRequisito,
            RedirectAttributes redirectAttributes) {

        try {
            mallaService.agregarPrerrequisito(id, idRequisito);
            redirectAttributes.addFlashAttribute("exito", "Prerrequisito agregado correctamente.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idPlan);
    }

    @PostMapping("/{id}/prerrequisitos/{idRequisito}/quitar")
    public String quitarPrerrequisito(
            @PathVariable Long id,
            @PathVariable Long idRequisito,
            @RequestParam("plan") Long idPlan,
            RedirectAttributes redirectAttributes) {

        try {
            mallaService.quitarPrerrequisito(id, idRequisito);
            redirectAttributes.addFlashAttribute("exito", "Prerrequisito eliminado.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idPlan);
    }

    // Estado del plan: BORRADOR, VIGENTE o INACTIVO
    @PostMapping("/planes/{idPlan}/estado")
    public String cambiarEstado(
            @PathVariable Long idPlan,
            @RequestParam("estado") String estado,
            RedirectAttributes redirectAttributes) {

        try {
            mallaService.cambiarEstadoPlan(idPlan, estado);
            redirectAttributes.addFlashAttribute("exito", "Estado del plan actualizado correctamente.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idPlan);
    }

    @PostMapping("/planes/{idPlan}/cursos/agregar")
    public String agregarCurso(
            @PathVariable Long idPlan,
            @Valid @ModelAttribute PlanCursoNuevoRequestDto dto,
            BindingResult bindingResult,
            RedirectAttributes redirectAttributes) {

        if (bindingResult.hasErrors()) {
            redirectAttributes.addFlashAttribute("error", bindingResult.getAllErrors().get(0).getDefaultMessage());
            return redirigir(idPlan);
        }

        try {
            mallaService.agregarCurso(idPlan, dto);
            redirectAttributes.addFlashAttribute("exito", "Curso agregado a la malla correctamente.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idPlan);
    }

    @PostMapping("/{id}/quitar")
    public String quitarCurso(
            @PathVariable Long id,
            @RequestParam("plan") Long idPlan,
            RedirectAttributes redirectAttributes) {

        try {
            String codigo = mallaService.quitarCurso(id);
            redirectAttributes.addFlashAttribute("exito", "El curso " + codigo + " se quitó de la malla.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return redirigir(idPlan);
    }

    // Método auxiliar privado
    private String redirigir(Long idPlan) {
        return "redirect:/malla?plan=" + idPlan;
    }
}
