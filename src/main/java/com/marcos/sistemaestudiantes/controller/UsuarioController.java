package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.RestablecerContrasenaRequestDto;
import com.marcos.sistemaestudiantes.dto.UsuarioRequestDto;
import com.marcos.sistemaestudiantes.dto.UsuarioResponseDto;
import com.marcos.sistemaestudiantes.service.UsuarioService;
import jakarta.validation.Valid;
import org.springframework.data.domain.Page;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.util.List;

/**
 * Usuarios del sistema (administrador): alta, edición de roles y docente vinculado,
 * activar/desactivar y restablecer contraseña.
 */
@Controller
@RequestMapping("/usuarios")
public class UsuarioController {

    private final UsuarioService usuarioService;

    public UsuarioController(UsuarioService usuarioService) {
        this.usuarioService = usuarioService;
    }

    // ?docente=ID abre "Nuevo usuario" con ese docente elegido (desde la lista de Docentes)
    @GetMapping
    public String listar(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(name = "q", required = false) String busqueda,
            @RequestParam(name = "docente", required = false) Long idDocente,
            Model model) {
        model.addAttribute("docentePreseleccionado", idDocente);
        return cargarVistaPaginada(model, usuarioVacio(), null, false, busqueda, page, size);
    }

    @PostMapping("/guardar")
    public String guardar(
            @RequestParam(name = "id", required = false) Long id,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @Valid @ModelAttribute("usuario") UsuarioRequestDto dto,
            BindingResult bindingResult,
            Authentication authentication,
            Model model,
            RedirectAttributes redirectAttributes) {

        if (bindingResult.hasErrors()) {
            return cargarVistaPaginada(model, dto, id, true, null, page, size);
        }

        try {
            if (id == null) {
                usuarioService.crear(dto);
                redirectAttributes.addFlashAttribute("exito", "Usuario creado correctamente.");
            } else {
                usuarioService.actualizar(id, dto, authentication.getName());
                redirectAttributes.addFlashAttribute("exito", "Usuario actualizado correctamente.");
            }
            return "redirect:/usuarios?page=" + page + "&size=" + size;
        } catch (IllegalArgumentException e) {
            model.addAttribute("error", e.getMessage());
            return cargarVistaPaginada(model, dto, id, true, null, page, size);
        }
    }

    @PostMapping("/{id}/desactivar")
    public String desactivar(@PathVariable Long id,
                             @RequestParam(defaultValue = "0") int page,
                             @RequestParam(defaultValue = "10") int size,
                             Authentication authentication,
                             RedirectAttributes redirectAttributes) {
        return cambiarEstado(id, false, page, size, authentication, redirectAttributes);
    }

    @PostMapping("/{id}/activar")
    public String activar(@PathVariable Long id,
                          @RequestParam(defaultValue = "0") int page,
                          @RequestParam(defaultValue = "10") int size,
                          Authentication authentication,
                          RedirectAttributes redirectAttributes) {
        return cambiarEstado(id, true, page, size, authentication, redirectAttributes);
    }

    @PostMapping("/{id}/contrasena")
    public String restablecerContrasena(@PathVariable Long id,
                                        @RequestParam(defaultValue = "0") int page,
                                        @RequestParam(defaultValue = "10") int size,
                                        @Valid @ModelAttribute RestablecerContrasenaRequestDto dto,
                                        BindingResult bindingResult,
                                        RedirectAttributes redirectAttributes) {
        try {
            if (bindingResult.hasErrors()) {
                throw new IllegalArgumentException(bindingResult.getAllErrors().get(0).getDefaultMessage());
            }
            usuarioService.restablecerContrasena(id, dto.nueva());
            redirectAttributes.addFlashAttribute("exito", "Contraseña restablecida. Compártela con el usuario por un medio seguro.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/usuarios?page=" + page + "&size=" + size;
    }

    // Métodos auxiliares privados
    private String cambiarEstado(Long id, boolean activo, int page, int size,
                                 Authentication authentication, RedirectAttributes redirectAttributes) {
        try {
            usuarioService.cambiarEstado(id, activo, authentication.getName());
            redirectAttributes.addFlashAttribute("exito", activo ? "Usuario activado." : "Usuario desactivado: ya no podrá iniciar sesión.");
        } catch (IllegalArgumentException e) {
            redirectAttributes.addFlashAttribute("error", e.getMessage());
        }
        return "redirect:/usuarios?page=" + page + "&size=" + size;
    }

    private UsuarioRequestDto usuarioVacio() {
        return new UsuarioRequestDto("", "", "", null, List.of(), true);
    }

    private String cargarVistaPaginada(Model model, UsuarioRequestDto usuarioDto, Long id, boolean abrirModal,
                                       String busqueda, int page, int size) {
        Page<UsuarioResponseDto> paginaUsuarios = usuarioService.listarTodosPaginado(busqueda, page, size);

        model.addAttribute("pagina", paginaUsuarios);
        model.addAttribute("usuarios", paginaUsuarios.getContent());
        model.addAttribute("usuario", usuarioDto);
        model.addAttribute("usuarioId", id);
        model.addAttribute("abrirModal", abrirModal);
        model.addAttribute("busqueda", busqueda == null ? "" : busqueda.trim());
        model.addAttribute("docentesDisponibles", usuarioService.listarDocentesSinUsuario());
        // Al editar, el docente ya vinculado también debe poder elegirse
        model.addAttribute("usuarioEditado", id == null ? null : usuarioService.buscarPorId(id));
        return "usuarios/usuarios";
    }
}
