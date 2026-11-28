package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.CalendarioDiaDto;
import com.marcos.sistemaestudiantes.dto.ClaseCalendarioDto;
import com.marcos.sistemaestudiantes.dto.ClaseProgramadaDto;
import com.marcos.sistemaestudiantes.dto.EvaluacionSeccionDto;
import com.marcos.sistemaestudiantes.model.Seccion;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Calendario semanal del docente: las clases de todas sus secciones en una semana
 * (con las reprogramaciones aprobadas) y las evaluaciones que caen en cada clase.
 */
@Service
@Transactional(readOnly = true)
public class CalendarioDocenteService {

    private final SeccionService seccionService;
    private final ClaseService claseService;
    private final EvaluacionService evaluacionService;

    public CalendarioDocenteService(SeccionService seccionService,
                                    ClaseService claseService,
                                    EvaluacionService evaluacionService) {
        this.seccionService = seccionService;
        this.claseService = claseService;
        this.evaluacionService = evaluacionService;
    }

    // Lunes de la semana que contiene la fecha (hoy si es null)
    public LocalDate inicioDeSemana(LocalDate fecha) {
        LocalDate base = fecha == null ? LocalDate.now() : fecha;
        return base.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
    }

    /**
     * Los 7 días de la semana que empieza en {@code lunes}, cada uno con sus clases ordenadas por hora.
     * Una evaluación se marca en la primera clase de su sección ese día; si ese día no hay clase,
     * queda como aviso del día.
     */
    public List<CalendarioDiaDto> semana(Long idDocente, LocalDate lunes) {
        LocalDate domingo = lunes.plusDays(6);
        List<ClaseCalendarioDto> clases = new ArrayList<>();
        Map<LocalDate, List<String>> sinClase = new HashMap<>();

        for (Seccion seccion : seccionService.listarDelDocente(idDocente)) {
            List<ClaseProgramadaDto> clasesSeccion = claseService.clasesEntre(seccion.getId(), lunes, domingo);

            // Evaluaciones de la semana agrupadas por fecha: "PC1 · Práctica calificada 1"
            Map<LocalDate, List<String>> evaluacionesPorFecha = evaluacionService.listarPorSeccion(seccion.getId()).stream()
                    .filter(e -> e.fechaEfectiva() != null
                            && !e.fechaEfectiva().isBefore(lunes) && !e.fechaEfectiva().isAfter(domingo))
                    .collect(Collectors.groupingBy(EvaluacionSeccionDto::fechaEfectiva,
                            Collectors.mapping(e -> e.codigo() + " · " + e.nombre(), Collectors.toList())));

            Set<LocalDate> fechasConEvaluacionAsignada = new HashSet<>();
            for (ClaseProgramadaDto c : clasesSeccion) {
                List<String> evaluaciones = List.of();
                if (evaluacionesPorFecha.containsKey(c.fecha()) && fechasConEvaluacionAsignada.add(c.fecha())) {
                    evaluaciones = evaluacionesPorFecha.get(c.fecha());
                }
                clases.add(new ClaseCalendarioDto(
                        seccion.getId(),
                        seccion.getCodigo(),
                        seccion.getPlanCurso().getCurso().getCodigo(),
                        seccion.getPlanCurso().getCurso().getNombre(),
                        c.fecha(),
                        c.horaInicio(),
                        c.horaFin(),
                        c.aula(),
                        c.reprogramada(),
                        c.fechaOriginal(),
                        evaluaciones));
            }

            evaluacionesPorFecha.forEach((fecha, evaluaciones) -> {
                if (!fechasConEvaluacionAsignada.contains(fecha)) {
                    evaluaciones.forEach(ev -> sinClase.computeIfAbsent(fecha, f -> new ArrayList<>())
                            .add(ev + " (" + seccion.getCodigo() + ")"));
                }
            });
        }

        Map<LocalDate, List<ClaseCalendarioDto>> porDia = clases.stream()
                .collect(Collectors.groupingBy(ClaseCalendarioDto::fecha));

        List<CalendarioDiaDto> dias = new ArrayList<>();
        for (LocalDate fecha = lunes; !fecha.isAfter(domingo); fecha = fecha.plusDays(1)) {
            List<ClaseCalendarioDto> delDia = porDia.getOrDefault(fecha, List.of()).stream()
                    .sorted(Comparator.comparing(ClaseCalendarioDto::horaInicio))
                    .toList();
            dias.add(new CalendarioDiaDto(fecha, delDia, sinClase.getOrDefault(fecha, List.of())));
        }
        return dias;
    }
}
