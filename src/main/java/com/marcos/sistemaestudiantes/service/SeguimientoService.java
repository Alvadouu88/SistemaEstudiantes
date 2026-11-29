package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.SeguimientoEstudianteDto;
import com.marcos.sistemaestudiantes.dto.SeguimientoEstudianteDto.CursoSeguimientoDto;
import com.marcos.sistemaestudiantes.dto.SeguimientoEstudianteDto.DesaprobadoDto;
import com.marcos.sistemaestudiantes.dto.SeguimientoResumenDto;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.repository.PeriodoAcademicoRepository;
import com.marcos.sistemaestudiantes.repository.SeguimientoRepository;
import com.marcos.sistemaestudiantes.repository.SeguimientoRepository.DesaprobadoPendiente;
import com.marcos.sistemaestudiantes.repository.SeguimientoRepository.InscripcionSeguimiento;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.stream.Collectors;

/**
 * Seguimiento académico: nivel de riesgo de cada estudiante del periodo según sus
 * calificaciones, su asistencia y los cursos desaprobados que arrastra.
 *
 * Puntaje (los motivos se muestran al usuario):
 *   por curso del periodo   promedio parcial < 11 .......... +3
 *                           promedio parcial < 14 .......... +2
 *                           curso cerrado y desaprobado .... +3 (reemplaza al promedio)
 *                           asistencia < 70 % .............. +3
 *                           asistencia < 85 % .............. +1
 *                           lleva el curso por 2.ª vez o más  +1
 *   historial               cada curso desaprobado antes y aún no aprobado: +2 (máximo 3 cursos)
 * Nivel: ALTO >= 6, MEDIO 3–5, BAJO 1–2, SIN_RIESGO 0.
 */
@Service
@Transactional(readOnly = true)
public class SeguimientoService {

    public static final int NOTA_APROBATORIA = 14;
    private static final BigDecimal PROMEDIO_APROBATORIO = BigDecimal.valueOf(NOTA_APROBATORIA);
    private static final BigDecimal PROMEDIO_CRITICO = BigDecimal.valueOf(11);
    private static final int ASISTENCIA_CRITICA = 70;
    private static final int ASISTENCIA_OBSERVADA = 85;
    private static final int MAXIMO_DESAPROBADOS = 3;
    private static final int UMBRAL_ALTO = 6;
    private static final int UMBRAL_MEDIO = 3;

    private final SeguimientoRepository seguimientoRepository;
    private final PeriodoAcademicoRepository periodoRepository;

    public SeguimientoService(SeguimientoRepository seguimientoRepository,
                              PeriodoAcademicoRepository periodoRepository) {
        this.seguimientoRepository = seguimientoRepository;
        this.periodoRepository = periodoRepository;
    }

    // Todos los estudiantes con matrícula en el periodo, los de mayor riesgo primero
    public SeguimientoResumenDto resumen(Long idPeriodo) {
        PeriodoAcademico periodo = periodoRepository.findById(idPeriodo)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el periodo con ID: " + idPeriodo));

        List<SeguimientoEstudianteDto> detalle = evaluar(idPeriodo);
        return new SeguimientoResumenDto(
                periodo.getId(),
                periodo.getCodigo(),
                detalle.size(),
                contar(detalle, "ALTO"),
                contar(detalle, "MEDIO"),
                contar(detalle, "BAJO"),
                contar(detalle, "SIN_RIESGO"),
                detalle);
    }

    // Estudiantes que llevan al menos un curso con el docente (el nivel considera todos sus cursos)
    public List<SeguimientoEstudianteDto> listarDelDocente(Long idPeriodo, Long idDocente) {
        return evaluar(idPeriodo).stream()
                .filter(e -> e.cursos().stream().anyMatch(c -> idDocente.equals(c.idDocente())))
                .toList();
    }

    public SeguimientoEstudianteDto buscarEstudiante(Long idPeriodo, Long idEstudiante) {
        return evaluar(idPeriodo).stream()
                .filter(e -> e.idEstudiante().equals(idEstudiante))
                .findFirst()
                .orElseThrow(() -> new IllegalArgumentException("No se encontró matrícula del estudiante en el periodo."));
    }

    // Métodos auxiliares privados
    private List<SeguimientoEstudianteDto> evaluar(Long idPeriodo) {
        Map<Long, List<InscripcionSeguimiento>> porEstudiante = seguimientoRepository.inscripciones(idPeriodo).stream()
                .collect(Collectors.groupingBy(InscripcionSeguimiento::idEstudiante, LinkedHashMap::new, Collectors.toList()));

        // Un curso desaprobado varias veces cuenta una sola vez (el intento más reciente)
        Map<Long, List<DesaprobadoDto>> desaprobados = seguimientoRepository.desaprobadosPendientes(idPeriodo).stream()
                .collect(Collectors.groupingBy(DesaprobadoPendiente::idEstudiante, Collectors.collectingAndThen(
                        Collectors.toMap(DesaprobadoPendiente::codigoCurso,
                                d -> new DesaprobadoDto(d.codigoCurso(), d.nombreCurso(), d.periodo(), d.notaFinal()),
                                (anterior, reciente) -> reciente, LinkedHashMap::new),
                        mapa -> List.copyOf(mapa.values()))));

        return porEstudiante.values().stream()
                .map(cursos -> evaluarEstudiante(cursos, desaprobados.getOrDefault(cursos.get(0).idEstudiante(), List.of())))
                .sorted(Comparator.comparingInt(SeguimientoEstudianteDto::puntaje).reversed()
                        .thenComparing(SeguimientoEstudianteDto::estudiante))
                .toList();
    }

    private SeguimientoEstudianteDto evaluarEstudiante(List<InscripcionSeguimiento> inscripciones,
                                                       List<DesaprobadoDto> desaprobados) {
        int puntaje = 0;
        List<String> motivos = new ArrayList<>();
        List<CursoSeguimientoDto> cursos = new ArrayList<>();

        for (InscripcionSeguimiento i : inscripciones) {
            BigDecimal promedio = promedioVigente(i);
            Integer asistencia = porcentajeAsistencia(i);
            String curso = i.nombreCurso();

            if ("DESAPROBADO".equals(i.resultado())) {
                puntaje += 3;
                motivos.add("Desaprobó " + curso + " (" + i.notaFinal() + ")");
            } else if (promedio != null && promedio.compareTo(PROMEDIO_CRITICO) < 0) {
                puntaje += 3;
                motivos.add("Promedio crítico en " + curso + " (" + promedio + ")");
            } else if (promedio != null && promedio.compareTo(PROMEDIO_APROBATORIO) < 0 && i.notaFinal() == null) {
                puntaje += 2;
                motivos.add("Promedio desaprobatorio en " + curso + " (" + promedio + ")");
            }

            if (asistencia != null && asistencia < ASISTENCIA_CRITICA) {
                puntaje += 3;
                motivos.add("Asistencia crítica en " + curso + " (" + asistencia + " %)");
            } else if (asistencia != null && asistencia < ASISTENCIA_OBSERVADA) {
                puntaje += 1;
                motivos.add("Asistencia en observación en " + curso + " (" + asistencia + " %)");
            }

            if (i.vez() >= 2) {
                puntaje += 1;
                motivos.add("Lleva " + curso + " por " + i.vez() + ".ª vez");
            }

            cursos.add(new CursoSeguimientoDto(i.idSeccion(), i.idDocente(), i.codigoSeccion(), i.codigoCurso(), curso,
                    i.ciclo(), promedio, i.notaFinal(), i.resultado(), asistencia, i.vez()));
        }

        if (!desaprobados.isEmpty()) {
            puntaje += 2 * Math.min(desaprobados.size(), MAXIMO_DESAPROBADOS);
            motivos.add(desaprobados.size() == 1
                    ? "Arrastra 1 curso desaprobado (" + desaprobados.get(0).nombreCurso() + ")"
                    : "Arrastra " + desaprobados.size() + " cursos desaprobados");
        }

        InscripcionSeguimiento primera = inscripciones.get(0);
        return new SeguimientoEstudianteDto(
                primera.idEstudiante(),
                primera.codigoEstudiante(),
                primera.estudiante(),
                primera.plan(),
                nivel(puntaje),
                puntaje,
                promedio(cursos.stream().map(CursoSeguimientoDto::promedio).filter(Objects::nonNull).toList()),
                asistenciaGeneral(inscripciones),
                motivos,
                cursos,
                desaprobados);
    }

    private String nivel(int puntaje) {
        if (puntaje >= UMBRAL_ALTO) {
            return "ALTO";
        }
        if (puntaje >= UMBRAL_MEDIO) {
            return "MEDIO";
        }
        return puntaje > 0 ? "BAJO" : "SIN_RIESGO";
    }

    // Nota final si el curso ya cerró; si no, el promedio parcial de las notas registradas
    private BigDecimal promedioVigente(InscripcionSeguimiento i) {
        if (i.notaFinal() != null) {
            return BigDecimal.valueOf(i.notaFinal()).setScale(2, RoundingMode.HALF_UP);
        }
        return i.promedioParcial() == null ? null : i.promedioParcial().setScale(2, RoundingMode.HALF_UP);
    }

    private Integer porcentajeAsistencia(InscripcionSeguimiento i) {
        return i.clasesCerradas() == 0 ? null : Math.round(i.asistencias() * 100f / i.clasesCerradas());
    }

    private Integer asistenciaGeneral(List<InscripcionSeguimiento> inscripciones) {
        int cerradas = inscripciones.stream().mapToInt(InscripcionSeguimiento::clasesCerradas).sum();
        int asistencias = inscripciones.stream().mapToInt(InscripcionSeguimiento::asistencias).sum();
        return cerradas == 0 ? null : Math.round(asistencias * 100f / cerradas);
    }

    private BigDecimal promedio(List<BigDecimal> valores) {
        if (valores.isEmpty()) {
            return null;
        }
        return valores.stream().reduce(BigDecimal.ZERO, BigDecimal::add)
                .divide(BigDecimal.valueOf(valores.size()), 2, RoundingMode.HALF_UP);
    }

    private int contar(List<SeguimientoEstudianteDto> detalle, String nivel) {
        return (int) detalle.stream().filter(e -> nivel.equals(e.nivel())).count();
    }
}
