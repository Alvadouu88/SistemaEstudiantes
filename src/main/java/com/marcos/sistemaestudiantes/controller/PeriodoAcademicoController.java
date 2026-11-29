package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.PeriodoRequestDto;
import com.marcos.sistemaestudiantes.service.PeriodoAcademicoService;
import jakarta.validation.Valid;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

@Controller
@RequestMapping("/periodos")
public class PeriodoAcademicoController {

    private final PeriodoAcademicoService periodoService;

    public PeriodoAcademicoController(PeriodoAcademicoService periodoService) {
        this.periodoService = periodoService;
    }

    @GetMapping
    public String listar(Model model) {
        return cargarVista(model, new PeriodoRequestDto("", null, null, null, null, null), null, false);
    }

    @PostMapping("/guardar")
    public String guardar(
            @RequestParam(name = "id", required = false) Long id,
            @Valid @ModelAttribute("periodo") PeriodoRequestDto dto,
            BindingResult bindingResult,
            Model model,
            RedirectAttributes redirectAttributes) {

        if (bindingResult.hasErrors()) {
            return cargarVista(model, dto, id, true);
        }

        try {
            if (id == null) {
                int copiados = periodoService.crear(dto);
                redirectAttributes.addFlashAttribute("exito", copiados > 0
                        ? "Periodo creado. Se copiaron las evaluaciones de " + copiados + " curso(s)."
                        : "Periodo creado correctamente.");
            } else {
                periodoService.actualizar(id, dto);
                redirectAttributes.addFlashAttribute("exito", "Periodo actualizado correctamente.");
            }
            return "redirect:/periodos";
        } catch (IllegalArgumentException e) {
            model.addAttribute("error", e.getMessage());
            return cargarVista(model, dto, id, true);
        }
    }

    @PostMapping("/{id}/avanzar")
    public String avanzarEstado(@PathVariable Long id, RedirectAttributes redirectAttributes) {
        try {
            String estado = periodoService.avanzarEstado(id);
            redirectAttributes.addFlashAttribute("exito",
                    "EN_CURSO".equals(estado) ? "El periodo está en curso."
                            : "El periodo fue cerrado junto con sus secciones.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/periodos";
    }

    @PostMapping("/{id}/eliminar")
    public String eliminar(@PathVariable Long id, RedirectAttributes redirectAttributes) {
        try {
            periodoService.eliminar(id);
            redirectAttributes.addFlashAttribute("exito", "El periodo fue eliminado.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/periodos";
    }

    // Método auxiliar privado
    private String cargarVista(Model model, PeriodoRequestDto periodoDto, Long id, boolean abrirModal) {
        model.addAttribute("periodos", periodoService.listar());
        model.addAttribute("periodo", periodoDto);
        model.addAttribute("periodoId", id);
        model.addAttribute("abrirModal", abrirModal);
        return "periodos/periodos";
    }
}
