package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.PlanCursoRequestDto;
import com.marcos.sistemaestudiantes.dto.PlanCursoResponseDto;
import com.marcos.sistemaestudiantes.dto.PlanResumenDto;
import com.marcos.sistemaestudiantes.model.PlanCurso;
import com.marcos.sistemaestudiantes.model.PlanEstudio;
import com.marcos.sistemaestudiantes.repository.EvaluacionCursoRepository;
import com.marcos.sistemaestudiantes.repository.PlanCursoRepository;
import com.marcos.sistemaestudiantes.repository.PlanEstudioRepository;
import com.marcos.sistemaestudiantes.repository.SeccionRepository;
import org.springframework.dao.DataAccessException;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.Comparator;
import java.util.List;

/**
 * Malla curricular: créditos, horas y sesiones de cada curso del plan
 * y sus prerrequisitos.
 */
@Service
@Transactional(readOnly = true)
public class MallaService {

    private final PlanEstudioRepository planEstudioRepository;
    private final PlanCursoRepository planCursoRepository;
    private final SeccionRepository seccionRepository;
    private final EvaluacionCursoRepository evaluacionCursoRepository;

    public MallaService(PlanEstudioRepository planEstudioRepository,
                        PlanCursoRepository planCursoRepository,
                        SeccionRepository seccionRepository,
                        EvaluacionCursoRepository evaluacionCursoRepository) {
        this.planEstudioRepository = planEstudioRepository;
        this.planCursoRepository = planCursoRepository;
        this.seccionRepository = seccionRepository;
        this.evaluacionCursoRepository = evaluacionCursoRepository;
    }

    public List<PlanEstudio> listarPlanes() {
        return planEstudioRepository.findAll(Sort.by("codigo"));
    }

    // Planes de estudio con su resumen (tarjetas de Malla curricular)
    public List<PlanResumenDto> listarResumenPlanes() {
        return listarPlanes().stream()
                .map(plan -> {
                    List<PlanCurso> cursos = planCursoRepository.findByPlanEstudio_IdOrderByCicloAscCurso_CodigoAsc(plan.getId());
                    return new PlanResumenDto(
                            plan.getId(),
                            plan.getCodigo(),
                            plan.getNombre(),
                            plan.getCarrera().getNombre(),
                            plan.getEstado(),
                            plan.getCantidadCiclos(),
                            cursos.size(),
                            cursos.stream().map(PlanCurso::getCreditos).reduce(BigDecimal.ZERO, BigDecimal::add),
                            cursos.stream().mapToInt(c -> c.getPrerrequisitos().size()).sum());
                })
                .toList();
    }

    public PlanEstudio obtenerPlan(Long idPlan) {
        return planEstudioRepository.findById(idPlan)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el plan de estudios con ID: " + idPlan));
    }

    public List<PlanCursoResponseDto> listarCursosDelPlan(Long idPlan) {
        return planCursoRepository.findByPlanEstudio_IdOrderByCicloAscCurso_CodigoAsc(idPlan).stream()
                .map(this::toResponseDto)
                .toList();
    }

    // Planes de estudio en los que está el curso del catálogo
    public List<PlanCursoResponseDto> listarPlanesDelCurso(Long idCurso) {
        return planCursoRepository.findByCurso_IdOrderByPlanEstudio_CodigoAsc(idCurso).stream()
                .map(this::toResponseDto)
                .toList();
    }

    @Transactional
    public void actualizarConfiguracion(Long idPlanCurso, PlanCursoRequestDto dto) {
        PlanCurso planCurso = obtenerPorId(idPlanCurso);

        boolean cambiaHorario = planCurso.getHorasSemanales().compareTo(dto.horasSemanales()) != 0
                || !planCurso.getCantidadSesiones().equals(dto.cantidadSesiones());

        // Los horarios de las secciones no se pueden modificar: no cambiar horas/sesiones si ya hay secciones
        if (cambiaHorario && seccionRepository.existsByPlanCurso_IdAndEstadoNot(idPlanCurso, "CANCELADA")) {
            throw new IllegalArgumentException("El curso ya tiene secciones creadas: no se pueden cambiar las horas ni las sesiones.");
        }

        if (dto.cantidadSesiones() == 1 && evaluacionCursoRepository.existsByPlanCurso_IdAndSesion(idPlanCurso, (short) 2)) {
            throw new IllegalArgumentException("Hay evaluaciones programadas en la sesión 2: no se puede reducir a 1 sesión.");
        }

        planCurso.setCreditos(dto.creditos());
        planCurso.setHorasSemanales(dto.horasSemanales());
        planCurso.setCantidadSesiones(dto.cantidadSesiones());
        guardar(planCurso);
    }

    @Transactional
    public void agregarPrerrequisito(Long idPlanCurso, Long idRequisito) {
        PlanCurso planCurso = obtenerPorId(idPlanCurso);
        PlanCurso requisito = obtenerPorId(idRequisito);

        if (planCurso.getPrerrequisitos().stream().anyMatch(p -> p.getId().equals(idRequisito))) {
            throw new IllegalArgumentException("El curso ya tiene ese prerrequisito.");
        }

        planCurso.getPrerrequisitos().add(requisito);
        guardar(planCurso);
    }

    @Transactional
    public void quitarPrerrequisito(Long idPlanCurso, Long idRequisito) {
        PlanCurso planCurso = obtenerPorId(idPlanCurso);
        planCurso.getPrerrequisitos().removeIf(p -> p.getId().equals(idRequisito));
        guardar(planCurso);
    }

    // Métodos auxiliares privados
    private void guardar(PlanCurso planCurso) {
        try {
            planCursoRepository.saveAndFlush(planCurso);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    private PlanCurso obtenerPorId(Long id) {
        return planCursoRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el curso del plan con ID: " + id));
    }

    private PlanCursoResponseDto toResponseDto(PlanCurso entity) {
        List<PlanCursoResponseDto.PrerrequisitoDto> prerrequisitos = entity.getPrerrequisitos().stream()
                .map(p -> new PlanCursoResponseDto.PrerrequisitoDto(p.getId(), p.getCurso().getCodigo(), p.getCurso().getNombre()))
                .sorted(Comparator.comparing(PlanCursoResponseDto.PrerrequisitoDto::codigoCurso))
                .toList();

        return new PlanCursoResponseDto(
                entity.getId(),
                entity.getCiclo(),
                entity.getCurso().getCodigo(),
                entity.getCurso().getNombre(),
                entity.getCreditos(),
                entity.getHorasSemanales(),
                entity.getCantidadSesiones(),
                prerrequisitos,
                entity.getPlanEstudio().getCodigo()
        );
    }
}
