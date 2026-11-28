package com.marcos.sistemaestudiantes.controller;

import com.marcos.sistemaestudiantes.dto.CalendarioDiaDto;
import com.marcos.sistemaestudiantes.dto.ClaseCalendarioDto;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.service.CalendarioDocenteService;
import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Locale;
import java.util.stream.IntStream;

/**
 * Docente: calendario semanal con sus clases (8:00 a 24:00), navegable por semanas.
 */
@Controller
@RequestMapping("/mi-calendario")
public class CalendarioDocenteController {

    // Rango de horas que muestra el calendario: de 08:00 a 24:00
    private static final int HORA_INICIO = 8;
    private static final int HORA_FIN = 24;

    private static final DateTimeFormatter DIA_MES = DateTimeFormatter.ofPattern("d 'de' MMMM", Locale.forLanguageTag("es-PE"));
    private static final DateTimeFormatter DIA_MES_ANIO = DateTimeFormatter.ofPattern("d 'de' MMMM 'de' yyyy", Locale.forLanguageTag("es-PE"));

    private final CalendarioDocenteService calendarioService;
    private final UsuarioSecurityService usuarioService;

    public CalendarioDocenteController(CalendarioDocenteService calendarioService,
                                       UsuarioSecurityService usuarioService) {
        this.calendarioService = calendarioService;
        this.usuarioService = usuarioService;
    }

    @GetMapping
    public String ver(
            @RequestParam(name = "semana", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate semana,
            Authentication authentication,
            Model model) {
        Usuario usuario = usuarioService.obtenerUsuario(authentication.getName());
        if (usuario.getDocente() == null) {
            return "redirect:/inicio?error=no_es_docente";
        }

        LocalDate lunes = calendarioService.inicioDeSemana(semana);
        LocalDate domingo = lunes.plusDays(6);
        List<CalendarioDiaDto> semanaCompleta = calendarioService.semana(usuario.getDocente().getId(), lunes);

        // El domingo solo se muestra si tiene clases o evaluaciones
        CalendarioDiaDto diaDomingo = semanaCompleta.get(6);
        List<CalendarioDiaDto> dias = diaDomingo.clases().isEmpty() && diaDomingo.evaluacionesSinClase().isEmpty()
                ? semanaCompleta.subList(0, 6)
                : semanaCompleta;

        List<ClaseCalendarioDto> clases = semanaCompleta.stream().flatMap(d -> d.clases().stream()).toList();

        model.addAttribute("dias", dias);
        model.addAttribute("horas", IntStream.range(HORA_INICIO, HORA_FIN).boxed().toList());
        model.addAttribute("inicioCalendario", LocalTime.of(HORA_INICIO, 0));
        model.addAttribute("semanaAnterior", lunes.minusWeeks(1));
        model.addAttribute("semanaSiguiente", lunes.plusWeeks(1));
        model.addAttribute("esSemanaActual", lunes.equals(calendarioService.inicioDeSemana(null)));
        model.addAttribute("rangoTexto", "Del " + lunes.format(DIA_MES) + " al " + domingo.format(DIA_MES_ANIO));
        model.addAttribute("totalClases", clases.size());
        model.addAttribute("totalEvaluaciones", clases.stream().mapToLong(c -> c.evaluaciones().size()).sum()
                + semanaCompleta.stream().mapToLong(d -> d.evaluacionesSinClase().size()).sum());
        model.addAttribute("totalReprogramadas", clases.stream().filter(ClaseCalendarioDto::reprogramada).count());

        return "docente/calendario";
    }
}
