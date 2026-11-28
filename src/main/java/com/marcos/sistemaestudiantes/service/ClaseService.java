package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.ClaseProgramadaDto;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.model.SeccionHorario;
import com.marcos.sistemaestudiantes.model.SolicitudReprogramacion;
import com.marcos.sistemaestudiantes.repository.SeccionHorarioRepository;
import com.marcos.sistemaestudiantes.repository.SeccionRepository;
import com.marcos.sistemaestudiantes.repository.SolicitudReprogramacionRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.*;
import java.util.stream.Collectors;

/**
 * Calendario de clases de una sección: horarios semanales más las clases
 * reprogramadas por solicitudes aprobadas (que salen de su fecha original y
 * se dictan en la nueva fecha y horas).
 */
@Service
@Transactional(readOnly = true)
public class ClaseService {

    private final SeccionRepository seccionRepository;
    private final SeccionHorarioRepository seccionHorarioRepository;
    private final SolicitudReprogramacionRepository solicitudRepository;

    public ClaseService(SeccionRepository seccionRepository,
                        SeccionHorarioRepository seccionHorarioRepository,
                        SolicitudReprogramacionRepository solicitudRepository) {
        this.seccionRepository = seccionRepository;
        this.seccionHorarioRepository = seccionHorarioRepository;
        this.solicitudRepository = solicitudRepository;
    }

    /**
     * Clases desde ahora hasta {@code dias} días adelante (sin pasar el fin del periodo).
     * No incluye las que ya terminaron hoy.
     */
    public List<ClaseProgramadaDto> clasesProximas(Long idSeccion, int dias) {
        Seccion seccion = seccionRepository.findById(idSeccion)
                .orElseThrow(() -> new IllegalArgumentException("Sección no encontrada"));
        PeriodoAcademico periodo = seccion.getPeriodo();

        LocalDate hoy = LocalDate.now();
        LocalDate desde = hoy.isBefore(periodo.getFechaInicio()) ? periodo.getFechaInicio() : hoy;
        LocalDate hasta = hoy.plusDays(dias).isAfter(periodo.getFechaFin()) ? periodo.getFechaFin() : hoy.plusDays(dias);
        LocalDateTime ahora = LocalDateTime.now();

        List<SeccionHorario> horarios = seccionHorarioRepository.findBySeccionId(idSeccion);
        List<SolicitudReprogramacion> movidas = solicitudRepository
                .findByTipoAndEstadoAndHorario_Seccion_Id("CLASE", "APROBADA", idSeccion);

        // Clases que salieron de su fecha original: "idHorario|fecha"
        Set<String> canceladas = movidas.stream()
                .map(s -> s.getHorario().getId() + "|" + s.getFechaOriginal())
                .collect(Collectors.toSet());

        List<ClaseProgramadaDto> clases = new ArrayList<>();

        for (LocalDate fecha = desde; !fecha.isAfter(hasta); fecha = fecha.plusDays(1)) {
            int dia = fecha.getDayOfWeek().getValue();
            for (SeccionHorario h : horarios) {
                if (h.getDiaSemana() == dia && !canceladas.contains(h.getId() + "|" + fecha)) {
                    clases.add(new ClaseProgramadaDto(h.getId(), fecha, h.getHoraInicio(), h.getHoraFin(), h.getAula(), false, null));
                }
            }
        }

        for (SolicitudReprogramacion s : movidas) {
            LocalDate fecha = s.getFechaNueva();
            if (!fecha.isBefore(desde) && !fecha.isAfter(hasta)) {
                clases.add(new ClaseProgramadaDto(s.getHorario().getId(), fecha, s.getHoraInicioNueva(),
                        s.getHoraFinNueva(), s.getHorario().getAula(), true, s.getFechaOriginal()));
            }
        }

        return clases.stream()
                .filter(c -> c.fecha().atTime(c.horaFin()).isAfter(ahora))
                .sorted(Comparator.comparing(ClaseProgramadaDto::fecha).thenComparing(ClaseProgramadaDto::horaInicio))
                .toList();
    }

    /**
     * Clases de las próximas semanas que el docente puede pedir reprogramar:
     * en su fecha habitual (no movidas) y sin una solicitud pendiente.
     */
    public List<ClaseProgramadaDto> clasesReprogramables(Long idSeccion) {
        Set<String> pendientes = solicitudRepository
                .findByTipoAndEstadoAndHorario_Seccion_Id("CLASE", "PENDIENTE", idSeccion).stream()
                .map(s -> s.getHorario().getId() + "|" + s.getFechaOriginal())
                .collect(Collectors.toSet());

        return clasesProximas(idSeccion, 35).stream()
                .filter(c -> !c.reprogramada() && !pendientes.contains(c.getClave()))
                .toList();
    }

    // Clase que se está dictando en este momento (habilita abrir asistencia)
    public Optional<ClaseProgramadaDto> claseEnCurso(Long idSeccion) {
        LocalDate hoy = LocalDate.now();
        LocalTime ahora = LocalTime.now();
        return clasesProximas(idSeccion, 0).stream()
                .filter(c -> c.fecha().equals(hoy) && !ahora.isBefore(c.horaInicio()) && !ahora.isAfter(c.horaFin()))
                .findFirst();
    }

    // Próxima clase que aún no empieza
    public Optional<ClaseProgramadaDto> proximaClase(Long idSeccion) {
        LocalDateTime ahora = LocalDateTime.now();
        return clasesProximas(idSeccion, 120).stream()
                .filter(c -> c.fecha().atTime(c.horaInicio()).isAfter(ahora))
                .findFirst();
    }
}
