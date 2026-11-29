package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.EstudianteOpcionDto;
import com.marcos.sistemaestudiantes.dto.MatriculaDetalleDto;
import com.marcos.sistemaestudiantes.dto.MatriculaDetalleDto.InscripcionDto;
import com.marcos.sistemaestudiantes.dto.MatriculaRequestDto;
import com.marcos.sistemaestudiantes.dto.MatriculaResumenDto;
import com.marcos.sistemaestudiantes.dto.SeccionDisponibleDto;
import com.marcos.sistemaestudiantes.model.DetalleMatricula;
import com.marcos.sistemaestudiantes.model.Docente;
import com.marcos.sistemaestudiantes.model.Estudiante;
import com.marcos.sistemaestudiantes.model.EstudiantePlan;
import com.marcos.sistemaestudiantes.model.Matricula;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.model.PlanCurso;
import com.marcos.sistemaestudiantes.model.PlanEstudio;
import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.model.SeccionHorario;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.repository.DetalleMatriculaRepository;
import com.marcos.sistemaestudiantes.repository.EstudiantePlanRepository;
import com.marcos.sistemaestudiantes.repository.EstudianteRepository;
import com.marcos.sistemaestudiantes.repository.MatriculaRepository;
import com.marcos.sistemaestudiantes.repository.PeriodoAcademicoRepository;
import com.marcos.sistemaestudiantes.repository.PlanEstudioRepository;
import com.marcos.sistemaestudiantes.repository.SeccionHorarioRepository;
import com.marcos.sistemaestudiantes.repository.SeccionRepository;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Matrículas: un estudiante (con su plan activo) se matricula en un periodo y se inscribe
 * en secciones. Cupo, cruces de horario, curso repetido y prerrequisitos los valida la BD
 * (fn_validar_inscripcion); el retiro conserva el cobro.
 */
@Service
@Transactional(readOnly = true)
public class MatriculaService {

    private static final String[] DIAS = {"Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"};
    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("HH:mm");
    private static final DateTimeFormatter FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy");

    private final MatriculaRepository matriculaRepository;
    private final DetalleMatriculaRepository detalleRepository;
    private final EstudiantePlanRepository estudiantePlanRepository;
    private final EstudianteRepository estudianteRepository;
    private final PeriodoAcademicoRepository periodoRepository;
    private final SeccionRepository seccionRepository;
    private final SeccionHorarioRepository horarioRepository;
    private final PlanEstudioRepository planEstudioRepository;

    public MatriculaService(MatriculaRepository matriculaRepository,
                            DetalleMatriculaRepository detalleRepository,
                            EstudiantePlanRepository estudiantePlanRepository,
                            EstudianteRepository estudianteRepository,
                            PeriodoAcademicoRepository periodoRepository,
                            SeccionRepository seccionRepository,
                            SeccionHorarioRepository horarioRepository,
                            PlanEstudioRepository planEstudioRepository) {
        this.matriculaRepository = matriculaRepository;
        this.detalleRepository = detalleRepository;
        this.estudiantePlanRepository = estudiantePlanRepository;
        this.estudianteRepository = estudianteRepository;
        this.periodoRepository = periodoRepository;
        this.seccionRepository = seccionRepository;
        this.horarioRepository = horarioRepository;
        this.planEstudioRepository = planEstudioRepository;
    }

    // ==========================================
    // 1. CONSULTAS
    // ==========================================

    // Matrículas del periodo con búsqueda opcional por código o nombre del estudiante
    public List<MatriculaResumenDto> listarPorPeriodo(Long idPeriodo, String busqueda) {
        Map<Long, List<DetalleMatricula>> inscritos = detalleRepository
                .findByMatricula_Periodo_IdAndEstado(idPeriodo, "INSCRITO").stream()
                .collect(Collectors.groupingBy(d -> d.getMatricula().getId()));
        String texto = busqueda == null ? "" : busqueda.trim().toLowerCase(Locale.ROOT);

        return matriculaRepository.findByPeriodo_IdOrderByFechaMatriculaDescIdDesc(idPeriodo).stream()
                .map(m -> toResumenDto(m, inscritos.getOrDefault(m.getId(), List.of())))
                .filter(m -> texto.isEmpty()
                        || m.codigoEstudiante().toLowerCase(Locale.ROOT).contains(texto)
                        || m.estudiante().toLowerCase(Locale.ROOT).contains(texto))
                .toList();
    }

    public MatriculaDetalleDto obtenerDetalle(Long idMatricula) {
        Matricula matricula = obtenerPorId(idMatricula);
        List<DetalleMatricula> detalles = detalleRepository
                .findByMatricula_IdOrderBySeccion_PlanCurso_CicloAscSeccion_PlanCurso_Curso_NombreAsc(idMatricula);
        Map<Long, List<String>> horarios = horariosPorSeccion(detalles.stream().map(d -> d.getSeccion().getId()).toList());

        Estudiante e = matricula.getEstudiantePlan().getEstudiante();
        PeriodoAcademico periodo = matricula.getPeriodo();
        List<InscripcionDto> inscripciones = detalles.stream()
                .map(d -> {
                    Seccion s = d.getSeccion();
                    PlanCurso pc = s.getPlanCurso();
                    return new InscripcionDto(d.getId(), s.getId(), s.getCodigo(), pc.getCurso().getCodigo(),
                            pc.getCurso().getNombre(), pc.getCiclo(), pc.getCreditos(), nombreDocente(s.getDocente()),
                            horarios.getOrDefault(s.getId(), List.of()), d.getEstado(), d.getFechaRetiro());
                })
                .toList();

        return new MatriculaDetalleDto(
                matricula.getId(),
                e.getId(),
                e.getCodigo(),
                e.getApellidos() + ", " + e.getNombres(),
                matricula.getEstudiantePlan().getPlanEstudio().getNombre(),
                periodo.getId(),
                periodo.getCodigo(),
                periodo.getEstado(),
                periodo.getInicioMatricula(),
                periodo.getFinMatricula(),
                matricula.getFechaMatricula(),
                matricula.getEstado(),
                matricula.getRegistradoPor().getNombreUsuario(),
                inscripciones);
    }

    // Secciones abiertas del plan del estudiante en el periodo, sin las que ya tiene inscritas
    public List<SeccionDisponibleDto> listarSeccionesDisponibles(Long idMatricula) {
        Matricula matricula = obtenerPorId(idMatricula);
        Set<Long> inscritas = detalleRepository
                .findByMatricula_IdOrderBySeccion_PlanCurso_CicloAscSeccion_PlanCurso_Curso_NombreAsc(idMatricula).stream()
                .filter(d -> "INSCRITO".equals(d.getEstado()))
                .map(d -> d.getSeccion().getPlanCurso().getCurso().getId())
                .collect(Collectors.toSet());

        List<Seccion> secciones = seccionRepository
                .findByPeriodo_IdAndPlanCurso_PlanEstudio_IdAndEstadoOrderByPlanCurso_CicloAscPlanCurso_Curso_NombreAscCodigoAsc(
                        matricula.getPeriodo().getId(), matricula.getEstudiantePlan().getPlanEstudio().getId(), "ABIERTA")
                .stream()
                .filter(s -> !inscritas.contains(s.getPlanCurso().getCurso().getId()))
                .toList();
        Map<Long, List<String>> horarios = horariosPorSeccion(secciones.stream().map(Seccion::getId).toList());
        // Aprobados en periodos anteriores: para avisar antes del clic qué prerrequisito falta
        Set<Long> aprobados = Set.copyOf(detalleRepository.idsPlanCursoAprobados(
                matricula.getEstudiantePlan().getId(), matricula.getPeriodo().getFechaInicio()));

        return secciones.stream()
                .map(s -> {
                    PlanCurso pc = s.getPlanCurso();
                    List<String> requisitos = pc.getPrerrequisitos().stream()
                            .map(r -> r.getCurso().getCodigo())
                            .sorted()
                            .toList();
                    List<String> pendientes = pc.getPrerrequisitos().stream()
                            .filter(r -> !aprobados.contains(r.getId()))
                            .map(r -> r.getCurso().getCodigo() + " " + r.getCurso().getNombre())
                            .sorted()
                            .toList();
                    return new SeccionDisponibleDto(s.getId(), s.getCodigo(), pc.getCurso().getCodigo(),
                            pc.getCurso().getNombre(), pc.getCiclo(), pc.getCreditos(), nombreDocente(s.getDocente()),
                            horarios.getOrDefault(s.getId(), List.of()), s.getMatriculados(), s.getCupo(), requisitos, pendientes);
                })
                .toList();
    }

    // Estudiantes activos sin matrícula vigente en el periodo (una anulada se puede reactivar), con su plan activo o null
    public List<EstudianteOpcionDto> listarEstudiantesSinMatricula(Long idPeriodo) {
        Set<Long> matriculados = matriculaRepository.findByPeriodo_IdOrderByFechaMatriculaDescIdDesc(idPeriodo).stream()
                .filter(m -> !"ANULADA".equals(m.getEstado()))
                .map(m -> m.getEstudiantePlan().getEstudiante().getId())
                .collect(Collectors.toSet());
        Map<Long, String> planes = estudiantePlanRepository.findByEstadoAndEstudiante_Estado("ACTIVO", "ACTIVO").stream()
                .collect(Collectors.toMap(ep -> ep.getEstudiante().getId(), ep -> ep.getPlanEstudio().getCodigo(), (a, b) -> a));

        return estudianteRepository.findByEstado("ACTIVO").stream()
                .filter(e -> !matriculados.contains(e.getId()))
                .map(e -> new EstudianteOpcionDto(e.getId(), e.getCodigo(), e.getApellidos() + ", " + e.getNombres(),
                        planes.get(e.getId())))
                .sorted(Comparator.comparing(EstudianteOpcionDto::nombre))
                .toList();
    }

    // ==========================================
    // 2. OPERACIONES
    // ==========================================

    @Transactional
    public Long crear(MatriculaRequestDto dto, Usuario usuario) {
        Estudiante estudiante = estudianteRepository.findById(dto.idEstudiante())
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el estudiante con ID: " + dto.idEstudiante()));
        PeriodoAcademico periodo = periodoRepository.findById(dto.idPeriodo())
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el periodo con ID: " + dto.idPeriodo()));

        if (!"ACTIVO".equals(estudiante.getEstado())) {
            throw new IllegalArgumentException("Solo se pueden matricular estudiantes activos.");
        }
        if ("CERRADO".equals(periodo.getEstado())) {
            throw new IllegalArgumentException("El periodo " + periodo.getCodigo() + " ya está cerrado.");
        }
        // Solo puede haber una matrícula por periodo: si estaba anulada, se reactiva la misma
        Matricula existente = matriculaRepository
                .findFirstByEstudiantePlan_Estudiante_IdAndPeriodo_Id(estudiante.getId(), periodo.getId())
                .orElse(null);
        if (existente != null) {
            if (!"ANULADA".equals(existente.getEstado())) {
                throw new IllegalArgumentException("Ya existe una matrícula de " + estudiante.getCodigo()
                        + " en el periodo " + periodo.getCodigo() + ".");
            }
            existente.setEstado("REGISTRADA");
            existente.setFechaMatricula(LocalDate.now());
            existente.setRegistradoPor(usuario);
            guardarMatricula(existente);
            return existente.getId();
        }

        // Si tiene más de un plan activo, se usa el de ingreso más reciente; si no tiene, se le asigna el elegido
        EstudiantePlan plan = estudiantePlanRepository
                .findByEstudiante_IdAndEstadoOrderByFechaIngresoDesc(estudiante.getId(), "ACTIVO").stream()
                .findFirst()
                .orElseGet(() -> asignarPlan(estudiante, dto.idPlan()));

        Matricula matricula = Matricula.builder()
                .estudiantePlan(plan)
                .periodo(periodo)
                .registradoPor(usuario)
                .build();
        try {
            matriculaRepository.saveAndFlush(matricula);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
        return matricula.getId();
    }

    // Inscribe en la sección (solo dentro de la ventana de matrícula); si el curso se había retirado
    // de esa misma sección, se reinscribe
    @Transactional
    public void inscribir(Long idMatricula, Long idSeccion) {
        Matricula matricula = obtenerEditable(idMatricula);
        validarVentana(matricula.getPeriodo());
        Seccion seccion = seccionRepository.findById(idSeccion)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró la sección con ID: " + idSeccion));

        DetalleMatricula detalle = detalleRepository.findByMatricula_IdAndSeccion_Id(idMatricula, idSeccion)
                .orElse(null);
        if (detalle != null && "INSCRITO".equals(detalle.getEstado())) {
            throw new IllegalArgumentException("El estudiante ya está inscrito en la sección " + seccion.getCodigo() + ".");
        }
        if (detalle == null) {
            detalle = DetalleMatricula.builder().matricula(matricula).seccion(seccion).build();
        } else {
            detalle.setEstado("INSCRITO");
            detalle.setFechaRetiro(null);
        }
        guardar(detalle);
    }

    @Transactional
    public String retirar(Long idMatricula, Long idDetalle) {
        obtenerEditable(idMatricula);
        DetalleMatricula detalle = detalleRepository.findById(idDetalle)
                .filter(d -> d.getMatricula().getId().equals(idMatricula))
                .orElseThrow(() -> new IllegalArgumentException("No se encontró la inscripción en esta matrícula."));

        if (!"INSCRITO".equals(detalle.getEstado())) {
            throw new IllegalArgumentException("El curso ya estaba retirado.");
        }
        detalle.setEstado("RETIRADO");
        guardar(detalle);
        return detalle.getSeccion().getPlanCurso().getCurso().getNombre();
    }

    @Transactional
    public void confirmar(Long idMatricula) {
        Matricula matricula = obtenerEditable(idMatricula);
        if (!"REGISTRADA".equals(matricula.getEstado())) {
            throw new IllegalArgumentException("Solo se confirma una matrícula registrada.");
        }
        if (!detalleRepository.existsByMatricula_IdAndEstado(idMatricula, "INSCRITO")) {
            throw new IllegalArgumentException("Inscribe al menos un curso antes de confirmar la matrícula.");
        }
        matricula.setEstado("CONFIRMADA");
        guardarMatricula(matricula);
    }

    @Transactional
    public void anular(Long idMatricula) {
        Matricula matricula = obtenerEditable(idMatricula);
        if (detalleRepository.existsByMatricula_IdAndEstado(idMatricula, "INSCRITO")) {
            throw new IllegalArgumentException("La matrícula tiene cursos inscritos: retíralos antes de anularla.");
        }
        matricula.setEstado("ANULADA");
        guardarMatricula(matricula);
    }

    /**
     * Borra una matrícula creada por error: solo si está REGISTRADA y nunca tuvo cursos
     * (ni inscritos ni retirados). Devuelve el periodo para volver a su lista.
     */
    @Transactional
    public Long eliminar(Long idMatricula) {
        Matricula matricula = obtenerEditable(idMatricula);
        if (!"REGISTRADA".equals(matricula.getEstado())) {
            throw new IllegalArgumentException("Solo se puede eliminar una matrícula registrada; una confirmada se anula.");
        }
        if (detalleRepository.existsByMatricula_Id(idMatricula)) {
            throw new IllegalArgumentException("La matrícula ya tuvo cursos (inscritos o retirados): anúlala en lugar de eliminarla.");
        }

        Long idPeriodo = matricula.getPeriodo().getId();
        try {
            matriculaRepository.delete(matricula);
            matriculaRepository.flush();
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
        return idPeriodo;
    }

    // Métodos auxiliares privados
    private Matricula obtenerPorId(Long id) {
        return matriculaRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró la matrícula con ID: " + id));
    }

    // Primer ingreso: el estudiante queda en el plan elegido desde hoy
    private EstudiantePlan asignarPlan(Estudiante estudiante, Long idPlan) {
        if (idPlan == null) {
            throw new IllegalArgumentException("El estudiante no tiene un plan de estudios activo: elige el plan al que ingresa.");
        }
        PlanEstudio planEstudio = planEstudioRepository.findById(idPlan)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el plan de estudios con ID: " + idPlan));
        if (!"VIGENTE".equals(planEstudio.getEstado())) {
            throw new IllegalArgumentException("Solo se puede ingresar a un plan de estudios vigente.");
        }
        if (estudiantePlanRepository.findByEstudianteIdAndPlanEstudioId(estudiante.getId(), idPlan).isPresent()) {
            throw new IllegalArgumentException("El estudiante ya estuvo en el plan " + planEstudio.getCodigo()
                    + " y no está activo en él.");
        }
        try {
            return estudiantePlanRepository.saveAndFlush(EstudiantePlan.builder()
                    .estudiante(estudiante)
                    .planEstudio(planEstudio)
                    .fechaIngreso(LocalDate.now())
                    .estado("ACTIVO")
                    .build());
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    // La ventana del periodo también la valida la BD al registrar la matrícula (fn_validar_matricula);
    // para inscribir depende de la fecha de hoy y se valida aquí
    private void validarVentana(PeriodoAcademico periodo) {
        LocalDate hoy = LocalDate.now();
        if (hoy.isBefore(periodo.getInicioMatricula()) || hoy.isAfter(periodo.getFinMatricula())) {
            throw new IllegalArgumentException("La matrícula del periodo " + periodo.getCodigo() + " es del "
                    + periodo.getInicioMatricula().format(FECHA) + " al " + periodo.getFinMatricula().format(FECHA) + ".");
        }
    }

    // Solo se modifican matrículas registradas o confirmadas de periodos no cerrados
    private Matricula obtenerEditable(Long id) {
        Matricula matricula = obtenerPorId(id);
        if (!"REGISTRADA".equals(matricula.getEstado()) && !"CONFIRMADA".equals(matricula.getEstado())) {
            throw new IllegalArgumentException("La matrícula está " + MatriculaDetalleDto.textoEstado(matricula.getEstado())
                    .toLowerCase(Locale.ROOT) + ": no se puede modificar.");
        }
        if ("CERRADO".equals(matricula.getPeriodo().getEstado())) {
            throw new IllegalArgumentException("El periodo " + matricula.getPeriodo().getCodigo() + " ya está cerrado.");
        }
        return matricula;
    }

    private void guardar(DetalleMatricula detalle) {
        try {
            detalleRepository.saveAndFlush(detalle);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    private void guardarMatricula(Matricula matricula) {
        try {
            matriculaRepository.saveAndFlush(matricula);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    // idSeccion -> ["Lun 08:00–10:00", ...]
    private Map<Long, List<String>> horariosPorSeccion(List<Long> idsSeccion) {
        if (idsSeccion.isEmpty()) {
            return Map.of();
        }
        return horarioRepository.findBySeccion_IdInOrderByDiaSemanaAscHoraInicioAsc(idsSeccion).stream()
                .collect(Collectors.groupingBy(h -> h.getSeccion().getId(),
                        Collectors.mapping(this::formatearHorario, Collectors.toList())));
    }

    private String formatearHorario(SeccionHorario h) {
        return DIAS[h.getDiaSemana() - 1] + " " + h.getHoraInicio().format(HORA) + "–" + h.getHoraFin().format(HORA);
    }

    private String nombreDocente(Docente docente) {
        return docente.getApellidos() + ", " + docente.getNombres();
    }

    private MatriculaResumenDto toResumenDto(Matricula m, List<DetalleMatricula> inscritos) {
        Estudiante e = m.getEstudiantePlan().getEstudiante();
        return new MatriculaResumenDto(
                m.getId(),
                e.getId(),
                e.getCodigo(),
                e.getApellidos() + ", " + e.getNombres(),
                m.getEstudiantePlan().getPlanEstudio().getCodigo(),
                m.getPeriodo().getCodigo(),
                m.getFechaMatricula(),
                m.getEstado(),
                inscritos.size(),
                inscritos.stream().map(d -> d.getSeccion().getPlanCurso().getCreditos()).reduce(BigDecimal.ZERO, BigDecimal::add),
                m.getRegistradoPor().getNombreUsuario());
    }
}
