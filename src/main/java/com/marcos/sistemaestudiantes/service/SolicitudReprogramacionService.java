package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.EvaluacionSeccionDto;
import com.marcos.sistemaestudiantes.dto.SolicitudDto;
import com.marcos.sistemaestudiantes.model.*;
import com.marcos.sistemaestudiantes.repository.EvaluacionRepository;
import com.marcos.sistemaestudiantes.repository.SeccionHorarioRepository;
import com.marcos.sistemaestudiantes.repository.SolicitudReprogramacionRepository;
import com.marcos.sistemaestudiantes.repository.SolicitudReprogramacionVistaRepository;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Solicitudes de reprogramación: el docente solicita, el administrador aprueba o rechaza.
 * Las reglas (fechas dentro del periodo, docente de la sección, una pendiente a la vez,
 * sin notas / sin asistencia) las valida la BD.
 */
@Service
@Transactional(readOnly = true)
public class SolicitudReprogramacionService {

    private final SolicitudReprogramacionRepository solicitudRepository;
    private final SolicitudReprogramacionVistaRepository vistaRepository;
    private final EvaluacionRepository evaluacionRepository;
    private final SeccionHorarioRepository seccionHorarioRepository;
    private final EvaluacionService evaluacionService;
    private final CalificacionService calificacionService;

    public SolicitudReprogramacionService(SolicitudReprogramacionRepository solicitudRepository,
                                          SolicitudReprogramacionVistaRepository vistaRepository,
                                          EvaluacionRepository evaluacionRepository,
                                          SeccionHorarioRepository seccionHorarioRepository,
                                          EvaluacionService evaluacionService,
                                          CalificacionService calificacionService) {
        this.solicitudRepository = solicitudRepository;
        this.vistaRepository = vistaRepository;
        this.evaluacionRepository = evaluacionRepository;
        this.seccionHorarioRepository = seccionHorarioRepository;
        this.evaluacionService = evaluacionService;
        this.calificacionService = calificacionService;
    }

    // Evaluaciones de la sección que aún se pueden reprogramar (sin notas registradas)
    public List<EvaluacionSeccionDto> evaluacionesReprogramables(Long idSeccion) {
        Set<Long> conNotas = calificacionService.mapaNotas(idSeccion).values().stream()
                .flatMap(notas -> notas.keySet().stream())
                .collect(Collectors.toSet());
        return evaluacionService.listarPorSeccion(idSeccion).stream()
                .filter(e -> !conNotas.contains(e.id()))
                .toList();
    }

    public long contarPendientes() {
        return solicitudRepository.countByEstado("PENDIENTE");
    }

    // Administrador: por estado (las pendientes, las más antiguas primero) o todas
    public List<SolicitudDto> listar(String estado) {
        List<SolicitudReprogramacionVista> filas = (estado == null || estado.isBlank())
                ? vistaRepository.findAllByOrderBySolicitadoEnDesc()
                : vistaRepository.findByEstadoOrderBySolicitadoEnAsc(estado);
        return filas.stream().map(this::toDto).toList();
    }

    public List<SolicitudDto> listarDelUsuario(Long idUsuario) {
        return vistaRepository.findByIdSolicitanteOrderBySolicitadoEnDesc(idUsuario).stream().map(this::toDto).toList();
    }

    public List<SolicitudDto> listarPorSeccion(Long idSeccion) {
        return vistaRepository.findByIdSeccionOrderBySolicitadoEnDesc(idSeccion).stream().map(this::toDto).toList();
    }

    @Transactional
    public void solicitarEvaluacion(Long idSeccion, Long idEvaluacion, LocalDate fechaNueva, String motivo, Usuario usuario) {
        Evaluacion evaluacion = evaluacionRepository.findByIdAndSeccion_Id(idEvaluacion, idSeccion)
                .orElseThrow(() -> new IllegalArgumentException("La evaluación no pertenece a la sección."));

        guardar(SolicitudReprogramacion.builder()
                .tipo("EVALUACION")
                .evaluacion(evaluacion)
                // La BD reemplaza la fecha original por la fecha efectiva actual
                .fechaOriginal(LocalDate.now())
                .fechaNueva(obligatoria(fechaNueva, "La nueva fecha es obligatoria."))
                .motivo(validarMotivo(motivo))
                .solicitadoPor(usuario)
                .build());
    }

    /**
     * La clase reprogramada dura lo mismo que la original: el docente solo elige
     * la hora de inicio y la hora de fin se calcula con la duración del horario.
     */
    @Transactional
    public void solicitarClase(Long idSeccion, Long idHorario, LocalDate fechaOriginal, LocalDate fechaNueva,
                               LocalTime horaInicio, String motivo, Usuario usuario) {
        SeccionHorario horario = seccionHorarioRepository.findById(idHorario)
                .filter(h -> h.getSeccion().getId().equals(idSeccion))
                .orElseThrow(() -> new IllegalArgumentException("El horario no pertenece a la sección."));

        obligatoria(horaInicio, "La hora de inicio es obligatoria.");
        Duration duracion = Duration.between(horario.getHoraInicio(), horario.getHoraFin());
        LocalTime horaFin = horaInicio.plus(duracion);
        if (!horaFin.isAfter(horaInicio)) {
            throw new IllegalArgumentException("Con esa hora de inicio la clase terminaría después de la medianoche.");
        }

        guardar(SolicitudReprogramacion.builder()
                .tipo("CLASE")
                .horario(horario)
                .fechaOriginal(obligatoria(fechaOriginal, "Selecciona la clase que quieres reprogramar."))
                .fechaNueva(obligatoria(fechaNueva, "La nueva fecha es obligatoria."))
                .horaInicioNueva(horaInicio)
                .horaFinNueva(horaFin)
                .motivo(validarMotivo(motivo))
                .solicitadoPor(usuario)
                .build());
    }

    @Transactional
    public void aprobar(Long id, Usuario administrador, String comentario) {
        resolver(id, "APROBADA", administrador, comentario);
    }

    @Transactional
    public void rechazar(Long id, Usuario administrador, String comentario) {
        if (comentario == null || comentario.isBlank()) {
            throw new IllegalArgumentException("Indica el motivo del rechazo.");
        }
        resolver(id, "RECHAZADA", administrador, comentario);
    }

    // Métodos auxiliares privados
    private void resolver(Long id, String estado, Usuario administrador, String comentario) {
        SolicitudReprogramacion solicitud = solicitudRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró la solicitud con ID: " + id));

        if (comentario != null && comentario.trim().length() > 250) {
            throw new IllegalArgumentException("El comentario no debe superar los 250 caracteres.");
        }

        solicitud.setEstado(estado);
        solicitud.setResueltoPor(administrador);
        solicitud.setComentarioResolucion(comentario == null || comentario.isBlank() ? null : comentario.trim());
        guardar(solicitud);
    }

    private void guardar(SolicitudReprogramacion solicitud) {
        try {
            solicitudRepository.saveAndFlush(solicitud);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    private String validarMotivo(String motivo) {
        if (motivo == null || motivo.isBlank()) {
            throw new IllegalArgumentException("El motivo es obligatorio.");
        }
        if (motivo.trim().length() > 250) {
            throw new IllegalArgumentException("El motivo no debe superar los 250 caracteres.");
        }
        return motivo.trim();
    }

    private <T> T obligatoria(T valor, String mensaje) {
        if (valor == null) {
            throw new IllegalArgumentException(mensaje);
        }
        return valor;
    }

    private LocalDateTime local(OffsetDateTime fecha) {
        return fecha == null ? null : fecha.atZoneSameInstant(ZoneId.systemDefault()).toLocalDateTime();
    }

    private SolicitudDto toDto(SolicitudReprogramacionVista v) {
        return new SolicitudDto(
                v.getId(),
                v.getTipo(),
                v.getIdSeccion(),
                v.getCodigoSeccion(),
                v.getCodigoCurso(),
                v.getNombreCurso(),
                v.getDocente(),
                v.getCodigoEvaluacion(),
                v.getNombreEvaluacion(),
                v.getDiaSemana(),
                v.getHoraInicioOriginal(),
                v.getHoraFinOriginal(),
                v.getFechaOriginal(),
                v.getFechaNueva(),
                v.getHoraInicioNueva(),
                v.getHoraFinNueva(),
                v.getMotivo(),
                v.getEstado(),
                v.getSolicitante(),
                local(v.getSolicitadoEn()),
                v.getResolutor(),
                local(v.getResueltoEn()),
                v.getComentarioResolucion()
        );
    }
}
