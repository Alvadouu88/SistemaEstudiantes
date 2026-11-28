package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.DashboardDto;
import com.marcos.sistemaestudiantes.dto.DashboardDto.AlumnoRiesgo;
import com.marcos.sistemaestudiantes.dto.DashboardDto.BarraDistribucion;
import com.marcos.sistemaestudiantes.dto.DashboardDto.Indicadores;
import com.marcos.sistemaestudiantes.dto.DashboardDto.RendimientoCurso;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.repository.DashboardRepository;
import com.marcos.sistemaestudiantes.repository.DashboardRepository.Inscripcion;
import com.marcos.sistemaestudiantes.repository.DashboardRepository.ResumenSecciones;
import com.marcos.sistemaestudiantes.repository.PeriodoAcademicoRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;
import java.util.stream.Collectors;

/**
 * Indicadores del periodo, alertas académicas, pendientes del administrador
 * y rendimiento por curso.
 */
@Service
@Transactional(readOnly = true)
public class DashboardService {

    // Reglas de alerta
    private static final BigDecimal PROMEDIO_RIESGO = BigDecimal.valueOf(13);
    private static final BigDecimal ASISTENCIA_MINIMA = BigDecimal.valueOf(70);
    private static final int NOTA_APROBATORIA = 14;

    // Rangos de la distribución de promedios (nota mínima aprobatoria: 14)
    private static final int[][] RANGOS = {{0, 7}, {8, 10}, {11, 13}, {14, 16}, {17, 20}};

    private final DashboardRepository dashboardRepository;
    private final PeriodoAcademicoRepository periodoRepository;
    private final SolicitudReprogramacionService solicitudService;

    public DashboardService(DashboardRepository dashboardRepository,
                            PeriodoAcademicoRepository periodoRepository,
                            SolicitudReprogramacionService solicitudService) {
        this.dashboardRepository = dashboardRepository;
        this.periodoRepository = periodoRepository;
        this.solicitudService = solicitudService;
    }

    public DashboardDto obtener(Long idPeriodo) {
        PeriodoAcademico periodo = periodoRepository.findById(idPeriodo)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el periodo con ID: " + idPeriodo));

        List<Inscripcion> inscripciones = dashboardRepository.inscripciones(idPeriodo);
        ResumenSecciones secciones = dashboardRepository.resumenSecciones(idPeriodo);

        List<BigDecimal> vigentes = inscripciones.stream().map(this::promedioVigente).filter(Objects::nonNull).toList();

        return new DashboardDto(
                periodo.getId(),
                periodo.getCodigo(),
                periodo.getEstado(),
                indicadores(inscripciones, secciones, vigentes),
                alumnosEnRiesgo(inscripciones),
                dashboardRepository.notasPendientes(idPeriodo),
                dashboardRepository.esquemasIncompletos(idPeriodo),
                solicitudService.contarPendientes(),
                rendimientoPorCurso(inscripciones),
                distribucion(vigentes),
                vigentes.size()
        );
    }

    // Métodos auxiliares privados
    private Indicadores indicadores(List<Inscripcion> inscripciones, ResumenSecciones secciones, List<BigDecimal> vigentes) {
        List<Inscripcion> cerradas = inscripciones.stream().filter(i -> i.notaFinal() != null).toList();
        long aprobados = cerradas.stream().filter(i -> "APROBADO".equals(i.resultado())).count();

        return new Indicadores(
                (int) inscripciones.stream().map(Inscripcion::idEstudiante).distinct().count(),
                inscripciones.size(),
                secciones.abiertas(),
                secciones.borrador(),
                secciones.cupoAbiertas(),
                secciones.inscritosAbiertas(),
                secciones.cupoAbiertas() == 0 ? 0 : Math.round(secciones.inscritosAbiertas() * 100f / secciones.cupoAbiertas()),
                promedio(vigentes),
                cerradas.size(),
                cerradas.isEmpty() ? null : Math.round(aprobados * 100f / cerradas.size())
        );
    }

    // Promedio parcial < 13 (con notas registradas) o asistencia < 70% (con clases cerradas)
    private List<AlumnoRiesgo> alumnosEnRiesgo(List<Inscripcion> inscripciones) {
        List<AlumnoRiesgo> riesgo = new ArrayList<>();
        for (Inscripcion i : inscripciones) {
            List<String> motivos = new ArrayList<>();
            BigDecimal asistencia = porcentajeAsistencia(i);

            if (i.promedioParcial() != null && i.promedioParcial().compareTo(PROMEDIO_RIESGO) < 0) {
                motivos.add("Promedio bajo");
            }
            if (asistencia != null && asistencia.compareTo(ASISTENCIA_MINIMA) < 0) {
                motivos.add("Asistencia baja");
            }
            if (!motivos.isEmpty()) {
                riesgo.add(new AlumnoRiesgo(i.codigoEstudiante(), i.alumno(), i.nombreCurso(), i.codigoSeccion(),
                        redondear(i.promedioParcial()), asistencia, motivos));
            }
        }
        riesgo.sort(Comparator.comparing(AlumnoRiesgo::promedioParcial, Comparator.nullsLast(Comparator.naturalOrder())));
        return riesgo;
    }

    private List<RendimientoCurso> rendimientoPorCurso(List<Inscripcion> inscripciones) {
        Map<Long, List<Inscripcion>> porCurso = inscripciones.stream()
                .collect(Collectors.groupingBy(Inscripcion::idPlanCurso, LinkedHashMap::new, Collectors.toList()));

        return porCurso.values().stream()
                .map(lista -> {
                    Inscripcion primera = lista.get(0);
                    List<BigDecimal> vigentes = lista.stream().map(this::promedioVigente).filter(Objects::nonNull).toList();
                    List<Inscripcion> cerradas = lista.stream().filter(i -> i.notaFinal() != null).toList();
                    long aprobados = cerradas.stream().filter(i -> "APROBADO".equals(i.resultado())).count();
                    return new RendimientoCurso(
                            primera.codigoCurso(),
                            primera.nombreCurso(),
                            lista.size(),
                            promedio(vigentes),
                            cerradas.size(),
                            cerradas.isEmpty() ? null : Math.round(aprobados * 100f / cerradas.size()));
                })
                // Los de menor promedio primero: es donde hay que mirar
                .sorted(Comparator.comparing(RendimientoCurso::promedio, Comparator.nullsLast(Comparator.naturalOrder())))
                .toList();
    }

    private List<BarraDistribucion> distribucion(List<BigDecimal> vigentes) {
        int[] conteo = new int[RANGOS.length];
        for (BigDecimal valor : vigentes) {
            int nota = valor.setScale(0, RoundingMode.HALF_UP).intValue();
            for (int r = 0; r < RANGOS.length; r++) {
                if (nota >= RANGOS[r][0] && nota <= RANGOS[r][1]) {
                    conteo[r]++;
                }
            }
        }
        int maximo = Arrays.stream(conteo).max().orElse(0);

        List<BarraDistribucion> barras = new ArrayList<>();
        for (int r = 0; r < RANGOS.length; r++) {
            barras.add(new BarraDistribucion(
                    RANGOS[r][0] + "–" + RANGOS[r][1],
                    conteo[r],
                    maximo == 0 ? 0 : Math.round(conteo[r] * 100f / maximo),
                    RANGOS[r][0] >= NOTA_APROBATORIA));
        }
        return barras;
    }

    private BigDecimal promedioVigente(Inscripcion i) {
        if (i.notaFinal() != null) {
            return BigDecimal.valueOf(i.notaFinal());
        }
        return i.promedioParcial();
    }

    private BigDecimal porcentajeAsistencia(Inscripcion i) {
        return i.clasesCerradas() == 0 ? null
                : BigDecimal.valueOf(i.asistencias() * 100L).divide(BigDecimal.valueOf(i.clasesCerradas()), 1, RoundingMode.HALF_UP);
    }

    private BigDecimal promedio(List<BigDecimal> valores) {
        if (valores.isEmpty()) {
            return null;
        }
        return valores.stream().reduce(BigDecimal.ZERO, BigDecimal::add)
                .divide(BigDecimal.valueOf(valores.size()), 2, RoundingMode.HALF_UP);
    }

    private BigDecimal redondear(BigDecimal valor) {
        return valor == null ? null : valor.setScale(2, RoundingMode.HALF_UP);
    }
}
