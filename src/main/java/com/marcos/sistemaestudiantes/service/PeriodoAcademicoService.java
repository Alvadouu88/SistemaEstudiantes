package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.PeriodoRequestDto;
import com.marcos.sistemaestudiantes.dto.PeriodoResponseDto;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.model.PlanEstudio;
import com.marcos.sistemaestudiantes.repository.EvaluacionCursoRepository;
import com.marcos.sistemaestudiantes.repository.MatriculaRepository;
import com.marcos.sistemaestudiantes.repository.PeriodoAcademicoRepository;
import com.marcos.sistemaestudiantes.repository.PlanEstudioRepository;
import com.marcos.sistemaestudiantes.repository.SeccionRepository;
import org.springframework.dao.DataAccessException;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Locale;

/**
 * Periodos académicos. Estados: PLANIFICADO -> EN_CURSO -> CERRADO.
 */
@Service
@Transactional(readOnly = true)
public class PeriodoAcademicoService {

    private final PeriodoAcademicoRepository periodoRepository;
    private final SeccionRepository seccionRepository;
    private final MatriculaRepository matriculaRepository;
    private final EvaluacionCursoRepository evaluacionCursoRepository;
    private final PlanEstudioRepository planEstudioRepository;

    public PeriodoAcademicoService(PeriodoAcademicoRepository periodoRepository,
                                   SeccionRepository seccionRepository,
                                   MatriculaRepository matriculaRepository,
                                   EvaluacionCursoRepository evaluacionCursoRepository,
                                   PlanEstudioRepository planEstudioRepository) {
        this.periodoRepository = periodoRepository;
        this.seccionRepository = seccionRepository;
        this.matriculaRepository = matriculaRepository;
        this.evaluacionCursoRepository = evaluacionCursoRepository;
        this.planEstudioRepository = planEstudioRepository;
    }

    public List<PeriodoResponseDto> listar() {
        return periodoRepository.findAll(Sort.by("fechaInicio").descending()).stream()
                .map(this::toResponseDto)
                .toList();
    }

    public PeriodoResponseDto buscarPorId(Long id) {
        return toResponseDto(obtenerPorId(id));
    }

    /**
     * Crea el periodo como PLANIFICADO. Si se indica un periodo de origen, copia el
     * esquema de evaluaciones de todos los cursos. Devuelve los cursos copiados.
     */
    @Transactional
    public int crear(PeriodoRequestDto dto) {
        String codigo = normalizarTexto(dto.codigo());
        validarFechas(dto);

        if (periodoRepository.existsByCodigoIgnoreCase(codigo)) {
            throw new IllegalArgumentException("Ya existe un periodo con el código: " + codigo);
        }
        if (periodoRepository.existsByFechaInicioLessThanEqualAndFechaFinGreaterThanEqual(dto.fechaFin(), dto.fechaInicio())) {
            throw new IllegalArgumentException("Las fechas se cruzan con otro periodo académico.");
        }

        PeriodoAcademico periodo = PeriodoAcademico.builder()
                .codigo(codigo)
                .fechaInicio(dto.fechaInicio())
                .fechaFin(dto.fechaFin())
                .inicioMatricula(dto.inicioMatricula())
                .finMatricula(dto.finMatricula())
                .estado("PLANIFICADO")
                .build();

        guardar(periodo);

        return dto.periodoOrigen() == null ? 0 : copiarEvaluaciones(dto.periodoOrigen(), periodo.getId());
    }

    @Transactional
    public void actualizar(Long id, PeriodoRequestDto dto) {
        PeriodoAcademico periodo = obtenerPorId(id);
        String codigo = normalizarTexto(dto.codigo());

        if (!"PLANIFICADO".equals(periodo.getEstado())) {
            throw new IllegalArgumentException("Solo se puede editar un periodo planificado.");
        }
        validarFechas(dto);

        if (periodoRepository.existsByCodigoIgnoreCaseAndIdNot(codigo, id)) {
            throw new IllegalArgumentException("Ya existe otro periodo con el código: " + codigo);
        }
        if (periodoRepository.existsByFechaInicioLessThanEqualAndFechaFinGreaterThanEqualAndIdNot(dto.fechaFin(), dto.fechaInicio(), id)) {
            throw new IllegalArgumentException("Las fechas se cruzan con otro periodo académico.");
        }

        periodo.setCodigo(codigo);
        periodo.setFechaInicio(dto.fechaInicio());
        periodo.setFechaFin(dto.fechaFin());
        periodo.setInicioMatricula(dto.inicioMatricula());
        periodo.setFinMatricula(dto.finMatricula());
        guardar(periodo);
    }

    /**
     * PLANIFICADO -> EN_CURSO -> CERRADO. Solo puede haber un periodo en curso.
     */
    @Transactional
    public String avanzarEstado(Long id) {
        PeriodoAcademico periodo = obtenerPorId(id);

        String nuevoEstado = switch (periodo.getEstado()) {
            case "PLANIFICADO" -> "EN_CURSO";
            case "EN_CURSO" -> "CERRADO";
            default -> throw new IllegalArgumentException("El periodo ya está cerrado.");
        };

        if ("EN_CURSO".equals(nuevoEstado) && periodoRepository.existsByEstadoAndIdNot("EN_CURSO", id)) {
            throw new IllegalArgumentException("Ya hay otro periodo en curso. Ciérralo antes de iniciar este.");
        }

        periodo.setEstado(nuevoEstado);
        guardar(periodo);
        return nuevoEstado;
    }

    @Transactional
    public void eliminar(Long id) {
        PeriodoAcademico periodo = obtenerPorId(id);

        if (!"PLANIFICADO".equals(periodo.getEstado())) {
            throw new IllegalArgumentException("Solo se puede eliminar un periodo planificado.");
        }
        if (seccionRepository.countByPeriodo_Id(id) > 0 || matriculaRepository.existsByPeriodo_Id(id)) {
            throw new IllegalArgumentException("El periodo ya tiene secciones o matrículas: no se puede eliminar.");
        }

        try {
            // Sin secciones no hay notas: su esquema de evaluaciones se elimina junto con el periodo
            evaluacionCursoRepository.deleteAll(evaluacionCursoRepository.findByPeriodo_Id(id));
            periodoRepository.delete(periodo);
            periodoRepository.flush();
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    // Métodos auxiliares privados
    private int copiarEvaluaciones(Long periodoOrigen, Long periodoDestino) {
        int cursos = 0;
        try {
            for (PlanEstudio plan : planEstudioRepository.findAll()) {
                Integer copiados = evaluacionCursoRepository.clonarEsquemaPlan(plan.getId(), periodoOrigen, periodoDestino);
                cursos += copiados == null ? 0 : copiados;
            }
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
        return cursos;
    }

    private void validarFechas(PeriodoRequestDto dto) {
        if (dto.fechaFin().isBefore(dto.fechaInicio())) {
            throw new IllegalArgumentException("La fecha de fin no puede ser anterior a la fecha de inicio.");
        }
        if (dto.finMatricula().isBefore(dto.inicioMatricula())) {
            throw new IllegalArgumentException("El fin de matrícula no puede ser anterior a su inicio.");
        }
        if (dto.finMatricula().isAfter(dto.fechaFin())) {
            throw new IllegalArgumentException("La matrícula debe terminar antes del fin del periodo.");
        }
    }

    private void guardar(PeriodoAcademico periodo) {
        try {
            periodoRepository.saveAndFlush(periodo);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    private PeriodoAcademico obtenerPorId(Long id) {
        return periodoRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el periodo con ID: " + id));
    }

    private String normalizarTexto(String texto) {
        return texto == null ? "" : texto.trim().toUpperCase(Locale.ROOT);
    }

    private PeriodoResponseDto toResponseDto(PeriodoAcademico entity) {
        return new PeriodoResponseDto(
                entity.getId(),
                entity.getCodigo(),
                entity.getFechaInicio(),
                entity.getFechaFin(),
                entity.getInicioMatricula(),
                entity.getFinMatricula(),
                entity.getEstado(),
                seccionRepository.countByPeriodo_Id(entity.getId()),
                evaluacionCursoRepository.contarCursosConEsquema(entity.getId())
        );
    }
}
