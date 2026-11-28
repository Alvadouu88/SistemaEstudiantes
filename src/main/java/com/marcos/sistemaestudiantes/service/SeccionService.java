package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.CambioDocenteDto;
import com.marcos.sistemaestudiantes.dto.CursoSeccionesDto;
import com.marcos.sistemaestudiantes.dto.SeccionResumenDto;
import com.marcos.sistemaestudiantes.model.Docente;
import com.marcos.sistemaestudiantes.model.PlanCurso;
import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.model.SeccionDocenteHistorial;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.repository.DocenteRepository;
import com.marcos.sistemaestudiantes.repository.SeccionDocenteHistorialRepository;
import com.marcos.sistemaestudiantes.repository.SeccionRepository;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.ZoneId;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * Secciones: una sección tiene un solo docente, que se puede cambiar
 * dejando constancia en seccion_docente_historial.
 */
@Service
@Transactional(readOnly = true)
public class SeccionService {

    private final SeccionRepository seccionRepository;
    private final DocenteRepository docenteRepository;
    private final SeccionDocenteHistorialRepository historialRepository;

    public SeccionService(SeccionRepository seccionRepository,
                          DocenteRepository docenteRepository,
                          SeccionDocenteHistorialRepository historialRepository) {
        this.seccionRepository = seccionRepository;
        this.docenteRepository = docenteRepository;
        this.historialRepository = historialRepository;
    }

    public List<SeccionResumenDto> listarPorPeriodo(Long idPeriodo) {
        return seccionRepository.findByPeriodo_IdOrderByCodigoAsc(idPeriodo).stream()
                .map(this::toResumenDto)
                .toList();
    }

    // Secciones de un curso del plan en el periodo
    public List<SeccionResumenDto> listarPorPeriodoYCurso(Long idPeriodo, Long idPlanCurso) {
        return seccionRepository.findByPeriodo_IdOrderByCodigoAsc(idPeriodo).stream()
                .filter(s -> s.getPlanCurso().getId().equals(idPlanCurso))
                .map(this::toResumenDto)
                .toList();
    }

    // Cursos con secciones en el periodo, agrupados (tarjetas)
    public List<CursoSeccionesDto> listarCursosConSecciones(Long idPeriodo) {
        Map<Long, List<Seccion>> porCurso = seccionRepository.findByPeriodo_IdOrderByCodigoAsc(idPeriodo).stream()
                .collect(Collectors.groupingBy(s -> s.getPlanCurso().getId(), LinkedHashMap::new, Collectors.toList()));

        return porCurso.values().stream()
                .map(secciones -> {
                    PlanCurso pc = secciones.get(0).getPlanCurso();
                    return new CursoSeccionesDto(
                            pc.getId(),
                            pc.getCurso().getCodigo(),
                            pc.getCurso().getNombre(),
                            pc.getCiclo(),
                            pc.getPlanEstudio().getCodigo(),
                            secciones.size(),
                            secciones.stream().mapToInt(s -> s.getMatriculados() == null ? 0 : s.getMatriculados()).sum(),
                            secciones.stream().mapToInt(s -> s.getCupo()).sum(),
                            secciones.stream().map(s -> nombreDocente(s.getDocente())).distinct().toList());
                })
                .sorted(Comparator.comparing(CursoSeccionesDto::ciclo).thenComparing(CursoSeccionesDto::nombreCurso))
                .toList();
    }

    // Secciones de un docente que se dictan o se dictaron (sin borradores ni canceladas), por código
    public List<Seccion> listarDelDocente(Long idDocente) {
        return seccionRepository.findByDocenteId(idDocente).stream()
                .filter(s -> "ABIERTA".equals(s.getEstado()) || "CERRADA".equals(s.getEstado()))
                .sorted(Comparator.comparing(Seccion::getCodigo))
                .toList();
    }

    // Secciones del docente como resumen (API REST)
    public List<SeccionResumenDto> listarResumenDelDocente(Long idDocente) {
        return listarDelDocente(idDocente).stream()
                .map(this::toResumenDto)
                .toList();
    }

    // Secciones abiertas del docente (en las que puede pedir reprogramaciones)
    public List<Seccion> listarAbiertasDelDocente(Long idDocente) {
        return listarDelDocente(idDocente).stream()
                .filter(s -> "ABIERTA".equals(s.getEstado()))
                .toList();
    }

    public Seccion obtenerPorId(Long id) {
        return seccionRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró la sección con ID: " + id));
    }

    public List<Docente> listarDocentesActivos() {
        return docenteRepository.findByActivoTrue();
    }

    public List<CambioDocenteDto> listarHistorialDocentes(Long idSeccion) {
        return historialRepository.findBySeccion_IdOrderByCambiadoEnDesc(idSeccion).stream()
                .map(h -> new CambioDocenteDto(
                        h.getCambiadoEn().atZoneSameInstant(ZoneId.systemDefault()).toLocalDateTime(),
                        nombreDocente(h.getDocenteAnterior()),
                        nombreDocente(h.getDocenteNuevo()),
                        h.getMotivo(),
                        h.getCambiadoPor().getNombreMostrar()))
                .toList();
    }

    @Transactional
    public void cambiarDocente(Long idSeccion, Long idDocenteNuevo, String motivo, Usuario usuario) {
        if (motivo == null || motivo.isBlank()) {
            throw new IllegalArgumentException("El motivo del cambio de docente es obligatorio.");
        }
        if (motivo.trim().length() > 250) {
            throw new IllegalArgumentException("El motivo no debe superar los 250 caracteres.");
        }

        Seccion seccion = obtenerPorId(idSeccion);
        Docente anterior = seccion.getDocente();

        if (anterior.getId().equals(idDocenteNuevo)) {
            throw new IllegalArgumentException("El docente seleccionado ya está a cargo de la sección.");
        }

        Docente nuevo = docenteRepository.findById(idDocenteNuevo)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el docente con ID: " + idDocenteNuevo));

        seccion.setDocente(nuevo);

        try {
            seccionRepository.saveAndFlush(seccion);
            historialRepository.saveAndFlush(SeccionDocenteHistorial.builder()
                    .seccion(seccion)
                    .docenteAnterior(anterior)
                    .docenteNuevo(nuevo)
                    .motivo(motivo.trim())
                    .cambiadoPor(usuario)
                    .build());
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    // Métodos auxiliares privados
    private String nombreDocente(Docente docente) {
        return docente.getApellidos() + ", " + docente.getNombres();
    }

    private SeccionResumenDto toResumenDto(Seccion seccion) {
        return new SeccionResumenDto(
                seccion.getId(),
                seccion.getCodigo(),
                seccion.getPlanCurso().getCurso().getCodigo(),
                seccion.getPlanCurso().getCurso().getNombre(),
                seccion.getPeriodo().getCodigo(),
                seccion.getEstado(),
                seccion.getDocente().getId(),
                nombreDocente(seccion.getDocente()),
                seccion.getMatriculados(),
                seccion.getCupo()
        );
    }
}
