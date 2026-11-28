package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.CursoResponseDto;
import com.marcos.sistemaestudiantes.dto.PlanCursoNuevoRequestDto;
import com.marcos.sistemaestudiantes.dto.PlanCursoRequestDto;
import com.marcos.sistemaestudiantes.dto.PlanCursoResponseDto;
import com.marcos.sistemaestudiantes.dto.PlanResumenDto;
import com.marcos.sistemaestudiantes.model.Curso;
import com.marcos.sistemaestudiantes.model.PlanCurso;
import com.marcos.sistemaestudiantes.model.PlanEstudio;
import com.marcos.sistemaestudiantes.repository.CursoRepository;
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
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Malla curricular: estado del plan, cursos que lo forman (con sus créditos,
 * horas y sesiones) y sus prerrequisitos.
 */
@Service
@Transactional(readOnly = true)
public class MallaService {

    private final PlanEstudioRepository planEstudioRepository;
    private final PlanCursoRepository planCursoRepository;
    private final SeccionRepository seccionRepository;
    private final EvaluacionCursoRepository evaluacionCursoRepository;
    private final CursoRepository cursoRepository;

    private static final Set<String> ESTADOS_PLAN = Set.of("BORRADOR", "VIGENTE", "INACTIVO");

    public MallaService(PlanEstudioRepository planEstudioRepository,
                        PlanCursoRepository planCursoRepository,
                        SeccionRepository seccionRepository,
                        EvaluacionCursoRepository evaluacionCursoRepository,
                        CursoRepository cursoRepository) {
        this.planEstudioRepository = planEstudioRepository;
        this.planCursoRepository = planCursoRepository;
        this.seccionRepository = seccionRepository;
        this.evaluacionCursoRepository = evaluacionCursoRepository;
        this.cursoRepository = cursoRepository;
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

    // Cursos activos del catálogo que todavía no están en el plan (para "Agregar curso")
    public List<CursoResponseDto> listarCursosDisponibles(Long idPlan) {
        Set<Long> enPlan = planCursoRepository.findByPlanEstudioId(idPlan).stream()
                .map(pc -> pc.getCurso().getId())
                .collect(Collectors.toSet());

        return cursoRepository.findByActivoTrue().stream()
                .filter(c -> !enPlan.contains(c.getId()))
                .sorted(Comparator.comparing(Curso::getCodigo))
                .map(c -> new CursoResponseDto(c.getId(), c.getCodigo(), c.getNombre(), c.getTipo(), c.getActivo()))
                .toList();
    }

    @Transactional
    public void cambiarEstadoPlan(Long idPlan, String estado) {
        PlanEstudio plan = obtenerPlan(idPlan);
        String estadoNuevo = estado == null ? "" : estado.trim().toUpperCase(Locale.ROOT);

        if (!ESTADOS_PLAN.contains(estadoNuevo)) {
            throw new IllegalArgumentException("El estado debe ser BORRADOR, VIGENTE o INACTIVO.");
        }
        if (estadoNuevo.equals(plan.getEstado())) {
            throw new IllegalArgumentException("El plan ya se encuentra en ese estado.");
        }
        if ("VIGENTE".equals(estadoNuevo) && planCursoRepository.countByPlanEstudio_Id(idPlan) == 0) {
            throw new IllegalArgumentException("Agrega al menos un curso antes de poner el plan como vigente.");
        }

        plan.setEstado(estadoNuevo);
        try {
            planEstudioRepository.saveAndFlush(plan);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    @Transactional
    public void agregarCurso(Long idPlan, PlanCursoNuevoRequestDto dto) {
        PlanEstudio plan = obtenerPlan(idPlan);
        Curso curso = cursoRepository.findById(dto.idCurso())
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el curso con ID: " + dto.idCurso()));

        if (!Boolean.TRUE.equals(curso.getActivo())) {
            throw new IllegalArgumentException("El curso " + curso.getCodigo() + " está inactivo.");
        }
        if (planCursoRepository.existsByPlanEstudio_IdAndCurso_Id(idPlan, curso.getId())) {
            throw new IllegalArgumentException("El curso " + curso.getCodigo() + " ya forma parte de la malla.");
        }
        if (dto.ciclo() > plan.getCantidadCiclos()) {
            throw new IllegalArgumentException("El plan solo tiene " + plan.getCantidadCiclos() + " ciclos.");
        }

        guardar(PlanCurso.builder()
                .planEstudio(plan)
                .curso(curso)
                .ciclo(dto.ciclo())
                .creditos(dto.creditos())
                .horasSemanales(dto.horasSemanales())
                .cantidadSesiones(dto.cantidadSesiones())
                .build());
    }

    // Quita el curso de la malla (solo si nunca tuvo secciones); borra sus prerrequisitos y su esquema de evaluaciones
    @Transactional
    public String quitarCurso(Long idPlanCurso) {
        PlanCurso planCurso = obtenerPorId(idPlanCurso);
        String codigo = planCurso.getCurso().getCodigo();

        if (seccionRepository.existsByPlanCurso_Id(idPlanCurso)) {
            throw new IllegalArgumentException("El curso " + codigo + " ya tiene secciones: no se puede quitar de la malla.");
        }

        List<PlanCurso> dependientes = planCursoRepository.findByPrerrequisitos_Id(idPlanCurso);
        if (!dependientes.isEmpty()) {
            String cursos = dependientes.stream()
                    .map(pc -> pc.getCurso().getCodigo())
                    .sorted()
                    .collect(Collectors.joining(", "));
            throw new IllegalArgumentException("El curso " + codigo + " es prerrequisito de " + cursos + ": quita primero ese prerrequisito.");
        }

        try {
            evaluacionCursoRepository.deleteAll(evaluacionCursoRepository.findByPlanCurso_Id(idPlanCurso));
            planCurso.getPrerrequisitos().clear();
            planCursoRepository.delete(planCurso);
            planCursoRepository.flush();
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
        return codigo;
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
