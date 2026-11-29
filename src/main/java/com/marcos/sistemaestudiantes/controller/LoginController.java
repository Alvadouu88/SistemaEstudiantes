package com.marcos.sistemaestudiantes.controller;


import com.marcos.sistemaestudiantes.dto.ClaseProgramadaDto;
import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.repository.SeccionRepository;
import com.marcos.sistemaestudiantes.repository.UsuarioRepository;
import com.marcos.sistemaestudiantes.service.ClaseService;
import com.marcos.sistemaestudiantes.service.CursoService;
import com.marcos.sistemaestudiantes.service.DashboardService;
import com.marcos.sistemaestudiantes.service.DocenteService;
import com.marcos.sistemaestudiantes.service.EstudianteService;
import com.marcos.sistemaestudiantes.service.EvaluacionCursoService;
import com.marcos.sistemaestudiantes.service.PeriodoAcademicoService;
import jakarta.servlet.http.HttpSession;
import lombok.RequiredArgsConstructor;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

@Controller
@RequiredArgsConstructor
public class LoginController {

    private final UsuarioRepository usuarioRepository;
    private final SeccionRepository seccionRepository;
    private final ClaseService claseService;
    private final CursoService cursoService;
    private final DocenteService docenteService;
    private final EstudianteService estudianteService;
    private final DashboardService dashboardService;
    private final EvaluacionCursoService evaluacionCursoService;
    private final PeriodoAcademicoService periodoService;

    @GetMapping("/login")
    public String mostrarLogin(Authentication authentication) {
        // Si ya inició sesión, pasa directo a elegir el rol
        if (authentication != null && authentication.isAuthenticated()
                && !(authentication instanceof AnonymousAuthenticationToken)) {
            return "redirect:/seleccionar-rol";
        }
        return "login";
    }

    // Tras iniciar sesión: la misma pantalla de login con el modal de selección de rol
    @GetMapping("/seleccionar-rol")
    public String mostrarSelectorRol(
            Authentication authentication,
            HttpSession session,
            Model model
    ) {
        session.removeAttribute("rolActivo");

        List<String> roles = authentication.getAuthorities().stream()
                .map(GrantedAuthority::getAuthority)
                .filter(Objects::nonNull)
                .filter(rol -> rol.startsWith("ROLE_"))
                .map(rol -> rol.substring(5))
                .toList();

        String nombreMostrar = usuarioRepository.findByNombreUsuario(authentication.getName())
                .map(Usuario::getNombreMostrar)
                .orElse(authentication.getName());

        model.addAttribute("roles", roles);
        model.addAttribute("nombreUsuario", nombreMostrar);
        model.addAttribute("seleccionarRol", true);

        return "login";
    }

    @PostMapping("/seleccionar-rol")
    public String seleccionarRol(
            @RequestParam String rol,
            Authentication authentication,
            HttpSession session
    ) {
        boolean tieneRol = authentication.getAuthorities().stream()
                .map(GrantedAuthority::getAuthority)
                .anyMatch(("ROLE_" + rol)::equals);

        if (!tieneRol) {
            return "redirect:/seleccionar-rol?error=true";
        }

        session.setAttribute("rolActivo", rol);

        return "redirect:/inicio";
    }


    @GetMapping("/inicio")
    public String mostrarInicio(
            Authentication authentication,
            HttpSession session,
            Model model
    ) {
        String rolActivo = (String) session.getAttribute("rolActivo");

        if (rolActivo == null) {
            return "redirect:/seleccionar-rol";
        }

        model.addAttribute("nombreUsuario", authentication.getName());
        model.addAttribute("rolActivo", rolActivo);

        if ("DOCENTE".equals(rolActivo)) {
            Usuario usuario = usuarioRepository.findByNombreUsuario(authentication.getName())
                    .orElseThrow(() -> new RuntimeException("Usuario no encontrado"));

            // Secciones abiertas del docente con su próxima clase
            List<Seccion> misSecciones = usuario.getDocente() == null ? List.of()
                    : seccionRepository.findByDocenteId(usuario.getDocente().getId()).stream()
                    .filter(s -> "ABIERTA".equals(s.getEstado()))
                    .toList();

            Map<Long, ClaseProgramadaDto> proximasClases = new HashMap<>();
            misSecciones.forEach(s -> claseService.proximaClase(s.getId()).ifPresent(c -> proximasClases.put(s.getId(), c)));

            model.addAttribute("nombreMostrar", usuario.getNombreMostrar());
            model.addAttribute("secciones", misSecciones);
            model.addAttribute("proximasClases", proximasClases);

            return "inicio-docente";
        }

        // Inicio del administrador: lo que requiere atención en el periodo en curso y un resumen
        model.addAttribute("nombreMostrar", usuarioRepository.findByNombreUsuario(authentication.getName())
                .map(Usuario::getNombreMostrar)
                .orElse(authentication.getName()));
        model.addAttribute("estudiantesActivos", estudianteService.contarActivos());
        model.addAttribute("docentesActivos", docenteService.contarActivos());
        model.addAttribute("cursosActivos", cursoService.contarActivos());

        Long idPeriodo = evaluacionCursoService.periodoPorDefecto();
        if (idPeriodo != null) {
            model.addAttribute("periodo", periodoService.listar().stream()
                    .filter(p -> p.id().equals(idPeriodo)).findFirst().orElse(null));
            model.addAttribute("dashboard", dashboardService.obtener(idPeriodo));
        }

        return "inicio";
    }
}