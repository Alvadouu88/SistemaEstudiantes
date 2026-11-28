package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.EvaluacionCursoRequestDto;
import com.marcos.sistemaestudiantes.dto.EvaluacionCursoResponseDto;
import com.marcos.sistemaestudiantes.model.EvaluacionCurso;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.model.PlanCurso;
import com.marcos.sistemaestudiantes.repository.EvaluacionCursoRepository;
import com.marcos.sistemaestudiantes.repository.PeriodoAcademicoRepository;
import com.marcos.sistemaestudiantes.repository.PlanCursoRepository;
import org.springframework.dao.DataAccessException;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;
import java.util.Locale;

/**
 * Esquema de evaluaciones de un curso del plan en un periodo.
 * La BD replica cada evaluación en las secciones del curso.
 */
@Service
@Transactional(readOnly = true)
public class EvaluacionCursoService {

    private final EvaluacionCursoRepository evaluacionCursoRepository;
    private final PlanCursoRepository planCursoRepository;
    private final PeriodoAcademicoRepository periodoRepository;

    public EvaluacionCursoService(EvaluacionCursoRepository evaluacionCursoRepository,
                                  PlanCursoRepository planCursoRepository,
                                  PeriodoAcademicoRepository periodoRepository) {
        this.evaluacionCursoRepository = evaluacionCursoRepository;
        this.planCursoRepository = planCursoRepository;
        this.periodoRepository = periodoRepository;
    }

    public List<PeriodoAcademico> listarPeriodos() {
        return periodoRepository.findAll(Sort.by("fechaInicio").descending());
    }

    // Periodo por defecto: el que está en curso; si no hay, el más reciente
    public Long periodoPorDefecto() {
        List<PeriodoAcademico> periodos = listarPeriodos();
        return periodos.stream().filter(p -> "EN_CURSO".equals(p.getEstado())).findFirst()
                .or(() -> periodos.stream().findFirst())
                .map(PeriodoAcademico::getId)
                .orElse(null);
    }

    public List<EvaluacionCursoResponseDto> listar(Long idPlanCurso, Long idPeriodo) {
        return evaluacionCursoRepository
                .findByPlanCurso_IdAndPeriodo_IdOrderBySemanaAscSesionAscCodigoAsc(idPlanCurso, idPeriodo)
                .stream()
                .map(this::toResponseDto)
                .toList();
    }

    public BigDecimal sumaPesos(List<EvaluacionCursoResponseDto> evaluaciones) {
        return evaluaciones.stream()
                .map(EvaluacionCursoResponseDto::pesoPorcentaje)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    @Transactional
    public void crear(Long idPlanCurso, Long idPeriodo, EvaluacionCursoRequestDto dto) {
        validarPeriodoPlanificado(idPeriodo);
        String codigo = normalizarTexto(dto.codigo());

        BigDecimal sumaActual = sumaPesos(listar(idPlanCurso, idPeriodo));
        if (sumaActual.compareTo(BigDecimal.valueOf(100)) >= 0) {
            throw new IllegalArgumentException("La suma de pesos ya es 100%: reduce el peso de alguna evaluación antes de crear otra.");
        }

        if (evaluacionCursoRepository.existsByPlanCurso_IdAndPeriodo_IdAndCodigoIgnoreCase(idPlanCurso, idPeriodo, codigo)) {
            throw new IllegalArgumentException("Ya existe una evaluación con el código " + codigo + " en este curso y periodo.");
        }

        PlanCurso planCurso = planCursoRepository.findById(idPlanCurso)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el curso del plan con ID: " + idPlanCurso));
        PeriodoAcademico periodo = periodoRepository.findById(idPeriodo)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el periodo con ID: " + idPeriodo));

        EvaluacionCurso evaluacion = EvaluacionCurso.builder()
                .planCurso(planCurso)
                .periodo(periodo)
                .codigo(codigo)
                .nombre(dto.nombre().trim())
                .pesoPorcentaje(dto.pesoPorcentaje())
                .semana(dto.semana())
                .sesion(dto.sesion())
                .build();

        guardar(evaluacion);
    }

    @Transactional
    public void actualizar(Long id, EvaluacionCursoRequestDto dto) {
        EvaluacionCurso evaluacion = obtenerPorId(id);
        validarPeriodoPlanificado(evaluacion.getPeriodo().getId());
        String codigo = normalizarTexto(dto.codigo());

        if (evaluacionCursoRepository.existsByPlanCurso_IdAndPeriodo_IdAndCodigoIgnoreCaseAndIdNot(
                evaluacion.getPlanCurso().getId(), evaluacion.getPeriodo().getId(), codigo, id)) {
            throw new IllegalArgumentException("Ya existe otra evaluación con el código " + codigo + " en este curso y periodo.");
        }

        evaluacion.setCodigo(codigo);
        evaluacion.setNombre(dto.nombre().trim());
        evaluacion.setPesoPorcentaje(dto.pesoPorcentaje());
        evaluacion.setSemana(dto.semana());
        evaluacion.setSesion(dto.sesion());

        guardar(evaluacion);
    }

    @Transactional
    public void eliminar(Long id) {
        EvaluacionCurso evaluacion = obtenerPorId(id);
        validarPeriodoPlanificado(evaluacion.getPeriodo().getId());
        try {
            evaluacionCursoRepository.delete(evaluacion);
            evaluacionCursoRepository.flush();
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    @Transactional
    public int clonarDesdePeriodo(Long idPlanCurso, Long periodoOrigen, Long periodoDestino) {
        validarPeriodoPlanificado(periodoDestino);
        try {
            Integer total = evaluacionCursoRepository.clonarEsquema(idPlanCurso, periodoOrigen, periodoDestino);
            return total == null ? 0 : total;
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    // El esquema solo se edita mientras el periodo está planificado
    public boolean esPeriodoEditable(Long idPeriodo) {
        return idPeriodo != null && periodoRepository.findById(idPeriodo)
                .map(p -> "PLANIFICADO".equals(p.getEstado()))
                .orElse(false);
    }

    // Métodos auxiliares privados
    private void validarPeriodoPlanificado(Long idPeriodo) {
        if (!esPeriodoEditable(idPeriodo)) {
            throw new IllegalArgumentException("Solo se pueden crear o modificar evaluaciones en periodos planificados.");
        }
    }

    private void guardar(EvaluacionCurso evaluacion) {
        try {
            evaluacionCursoRepository.saveAndFlush(evaluacion);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    private EvaluacionCurso obtenerPorId(Long id) {
        return evaluacionCursoRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró la evaluación con ID: " + id));
    }

    private String normalizarTexto(String texto) {
        return texto == null ? "" : texto.trim().toUpperCase(Locale.ROOT);
    }

    private EvaluacionCursoResponseDto toResponseDto(EvaluacionCurso entity) {
        return new EvaluacionCursoResponseDto(
                entity.getId(),
                entity.getCodigo(),
                entity.getNombre(),
                entity.getPesoPorcentaje(),
                entity.getSemana(),
                entity.getSesion()
        );
    }
}
