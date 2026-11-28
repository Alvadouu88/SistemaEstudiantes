package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.EvaluacionSeccionDto;
import com.marcos.sistemaestudiantes.dto.PeriodoMatriculaDto;
import com.marcos.sistemaestudiantes.dto.ResumenPeriodoDto;
import com.marcos.sistemaestudiantes.dto.ResumenPeriodoDto.CursoPeriodoDto;
import com.marcos.sistemaestudiantes.dto.ResumenPeriodoDto.NotaEvaluacionDto;
import com.marcos.sistemaestudiantes.dto.ResumenPeriodoDto.SesionAsistenciaDto;
import com.marcos.sistemaestudiantes.model.*;
import com.marcos.sistemaestudiantes.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Historial académico por periodo: cursos matriculados, notas, promedios,
 * asistencia y ponderado del ciclo (promedio de notas finales ponderado por créditos).
 */
@Service
@Transactional(readOnly = true)
public class HistorialAcademicoService {

    private static final String[] DIAS = {"Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"};
    private static final DateTimeFormatter HORA = DateTimeFormatter.ofPattern("HH:mm");

    private final MatriculaRepository matriculaRepository;
    private final DetalleMatriculaRepository detalleMatriculaRepository;
    private final SeccionHorarioRepository seccionHorarioRepository;
    private final CalificacionRepository calificacionRepository;
    private final AsistenciaRepository asistenciaRepository;
    private final ResultadoCursoVistaRepository resultadoRepository;
    private final EvaluacionService evaluacionService;

    public HistorialAcademicoService(MatriculaRepository matriculaRepository,
                                     DetalleMatriculaRepository detalleMatriculaRepository,
                                     SeccionHorarioRepository seccionHorarioRepository,
                                     CalificacionRepository calificacionRepository,
                                     AsistenciaRepository asistenciaRepository,
                                     ResultadoCursoVistaRepository resultadoRepository,
                                     EvaluacionService evaluacionService) {
        this.matriculaRepository = matriculaRepository;
        this.detalleMatriculaRepository = detalleMatriculaRepository;
        this.seccionHorarioRepository = seccionHorarioRepository;
        this.calificacionRepository = calificacionRepository;
        this.asistenciaRepository = asistenciaRepository;
        this.resultadoRepository = resultadoRepository;
        this.evaluacionService = evaluacionService;
    }


    public List<PeriodoMatriculaDto> listarPeriodos(Long idEstudiante) {
        // Un estudiante con dos planes podría tener dos matrículas en el mismo periodo: se muestra una vez
        Map<Long, PeriodoMatriculaDto> periodos = new LinkedHashMap<>();
        for (Matricula m : matriculaRepository.findByEstudiantePlan_Estudiante_IdOrderByPeriodo_FechaInicioDesc(idEstudiante)) {
            PeriodoAcademico p = m.getPeriodo();
            periodos.putIfAbsent(p.getId(), new PeriodoMatriculaDto(
                    p.getId(), p.getCodigo(), p.getFechaInicio(), p.getEstado(), m.getEstado()));
        }
        return List.copyOf(periodos.values());
    }

    public ResumenPeriodoDto resumenPeriodo(Long idEstudiante, Long idPeriodo) {
        List<Matricula> matriculas = matriculaRepository
                .findByEstudiantePlan_Estudiante_IdOrderByPeriodo_FechaInicioDesc(idEstudiante).stream()
                .filter(m -> m.getPeriodo().getId().equals(idPeriodo))
                .toList();

        if (matriculas.isEmpty()) {
            throw new IllegalArgumentException("El estudiante no tiene matrícula en el periodo seleccionado.");
        }

        Matricula matricula = matriculas.get(0);
        PeriodoAcademico periodo = matricula.getPeriodo();

        List<DetalleMatricula> detalles = matriculas.stream()
                .flatMap(m -> detalleMatriculaRepository
                        .findByMatricula_IdOrderBySeccion_PlanCurso_CicloAscSeccion_PlanCurso_Curso_NombreAsc(m.getId()).stream())
                .toList();

        Map<Long, ResultadoCursoVista> resultados = resultadoRepository
                .findAllById(detalles.stream().map(DetalleMatricula::getId).toList()).stream()
                .collect(Collectors.toMap(ResultadoCursoVista::getIdDetalle, Function.identity()));

        List<CursoPeriodoDto> cursos = detalles.stream()
                .map(d -> toCursoDto(d, resultados.get(d.getId()), idEstudiante, periodo))
                .toList();

        List<DetalleMatricula> inscritos = detalles.stream().filter(d -> "INSCRITO".equals(d.getEstado())).toList();

        BigDecimal creditos = sumar(inscritos, pc -> pc.getCreditos());
        BigDecimal horas = sumar(inscritos, pc -> pc.getHorasSemanales());

        return new ResumenPeriodoDto(
                periodo.getCodigo(),
                periodo.getEstado(),
                matricula.getEstado(),
                matricula.getEstudiantePlan().getPlanEstudio().getNombre(),
                inscritos.size(),
                detalles.size() - inscritos.size(),
                creditos,
                horas,
                cicloRelativo(inscritos),
                ponderadoCiclo(cursos),
                (int) cursos.stream().filter(c -> c.notaFinal() != null).count(),
                cursos
        );
    }

    // Métodos auxiliares privados

    /**
     * Ponderado del ciclo = Σ(nota final × créditos) / Σ créditos, solo con cursos que
     * ya tienen nota final (no retirados). Se redondea a 2 decimales.
     */
    private BigDecimal ponderadoCiclo(List<CursoPeriodoDto> cursos) {
        BigDecimal sumaPuntos = BigDecimal.ZERO;
        BigDecimal sumaCreditos = BigDecimal.ZERO;

        for (CursoPeriodoDto curso : cursos) {
            if (curso.notaFinal() == null || "RETIRADO".equals(curso.resultado())) {
                continue;
            }
            sumaPuntos = sumaPuntos.add(BigDecimal.valueOf(curso.notaFinal()).multiply(curso.creditos()));
            sumaCreditos = sumaCreditos.add(curso.creditos());
        }

        return sumaCreditos.signum() == 0 ? null : sumaPuntos.divide(sumaCreditos, 2, RoundingMode.HALF_UP);
    }

    // Ciclo del plan más frecuente entre los cursos inscritos (en empate, el mayor)
    private Short cicloRelativo(List<DetalleMatricula> inscritos) {
        return inscritos.stream()
                .collect(Collectors.groupingBy(d -> d.getSeccion().getPlanCurso().getCiclo(), Collectors.counting()))
                .entrySet().stream()
                .max(Map.Entry.<Short, Long>comparingByValue().thenComparing(Map.Entry.comparingByKey()))
                .map(Map.Entry::getKey)
                .orElse(null);
    }

    private BigDecimal sumar(List<DetalleMatricula> detalles, Function<PlanCurso, BigDecimal> campo) {
        return detalles.stream()
                .map(d -> campo.apply(d.getSeccion().getPlanCurso()))
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    private CursoPeriodoDto toCursoDto(DetalleMatricula detalle, ResultadoCursoVista resultado,
                                      Long idEstudiante, PeriodoAcademico periodo) {
        Seccion seccion = detalle.getSeccion();
        PlanCurso planCurso = seccion.getPlanCurso();
        Curso curso = planCurso.getCurso();

        List<SeccionHorario> horarios = seccionHorarioRepository.findBySeccionId(seccion.getId()).stream()
                .sorted(Comparator.comparing(SeccionHorario::getDiaSemana).thenComparing(SeccionHorario::getHoraInicio))
                .toList();

        // Notas del estudiante por evaluación
        Map<Long, BigDecimal> notas = calificacionRepository.findByDetalleMatricula_Id(detalle.getId()).stream()
                .collect(Collectors.toMap(c -> c.getEvaluacion().getId(), Calificacion::getNota));

        List<EvaluacionSeccionDto> evaluacionesSeccion = evaluacionService.listarPorSeccion(seccion.getId());

        List<NotaEvaluacionDto> evaluaciones = evaluacionesSeccion.stream()
                .map(e -> new NotaEvaluacionDto(e.codigo(), e.nombre(), e.pesoPorcentaje(), e.fechaEfectiva(), notas.get(e.id())))
                .toList();

        // Asistencia: solo cuentan las sesiones cerradas
        List<Asistencia> asistencia = asistenciaRepository.findByDetalleMatricula_IdOrderBySesion_FechaAsc(detalle.getId());
        List<SesionAsistenciaDto> sesiones = asistencia.stream()
                .map(a -> new SesionAsistenciaDto(
                        a.getSesion().getFecha(),
                        a.getSesion().getTema(),
                        Boolean.TRUE.equals(a.getAsistio()),
                        "CERRADA".equals(a.getSesion().getEstado())))
                .toList();

        int cerradas = (int) sesiones.stream().filter(SesionAsistenciaDto::cerrada).count();
        int asistencias = (int) sesiones.stream().filter(s -> s.cerrada() && s.asistio()).count();
        BigDecimal porcentaje = cerradas == 0 ? null
                : BigDecimal.valueOf(asistencias * 100L).divide(BigDecimal.valueOf(cerradas), 1, RoundingMode.HALF_UP);

        String modalidad = horarios.stream()
                .map(h -> "VIRTUAL".equals(h.getModalidad()) ? "Virtual" : "Presencial")
                .distinct()
                .collect(Collectors.joining(" / "));

        return new CursoPeriodoDto(
                detalle.getId(),
                curso.getCodigo(),
                curso.getNombre(),
                seccion.getCodigo(),
                seccion.getDocente().getApellidos() + ", " + seccion.getDocente().getNombres(),
                modalidad.isEmpty() ? "-" : modalidad,
                horarios.stream().map(this::formatearHorario).toList(),
                planCurso.getHorasSemanales(),
                planCurso.getCreditos(),
                detalleMatriculaRepository.contarVecesCurso(idEstudiante, curso.getId(), periodo.getFechaInicio()),
                detalle.getEstado(),
                detalle.getFechaRetiro(),
                evaluaciones,
                formula(evaluacionesSeccion),
                resultado == null ? null : resultado.getPromedioPonderado(),
                resultado == null ? null : resultado.getNotaFinal(),
                resultado == null ? "PENDIENTE" : resultado.getResultado(),
                cerradas,
                asistencias,
                cerradas - asistencias,
                porcentaje,
                sesiones
        );
    }

    // Ej.: 20%*[PC1] + 30%*[EP] + 20%*[PC2] + 30%*[EF]
    private String formula(List<EvaluacionSeccionDto> evaluaciones) {
        return evaluaciones.stream()
                .map(e -> e.pesoPorcentaje().stripTrailingZeros().toPlainString() + "%*[" + e.codigo() + "]")
                .collect(Collectors.joining(" + "));
    }

    private String formatearHorario(SeccionHorario h) {
        return DIAS[h.getDiaSemana() - 1] + ": " + h.getHoraInicio().format(HORA) + " - " + h.getHoraFin().format(HORA);
    }

}
