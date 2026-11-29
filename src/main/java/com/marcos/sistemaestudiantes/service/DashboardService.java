package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.DashboardDto;
import com.marcos.sistemaestudiantes.dto.SeguimientoEstudianteDto;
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
    // Nota mínima aprobatoria (la misma del seguimiento académico)
    private static final int NOTA_APROBATORIA = SeguimientoService.NOTA_APROBATORIA;

    // Rangos de la distribución de promedios (nota mínima aprobatoria: 14)
    private static final int[][] RANGOS = {{0, 7}, {8, 10}, {11, 13}, {14, 16}, {17, 20}};

    private final DashboardRepository dashboardRepository;
    private final PeriodoAcademicoRepository periodoRepository;
    private final SolicitudReprogramacionService solicitudService;
    private final SeguimientoService seguimientoService;

    public DashboardService(DashboardRepository dashboardRepository,
                            PeriodoAcademicoRepository periodoRepository,
                            SolicitudReprogramacionService solicitudService,
                            SeguimientoService seguimientoService) {
        this.dashboardRepository = dashboardRepository;
        this.periodoRepository = periodoRepository;
        this.solicitudService = solicitudService;
        this.seguimientoService = seguimientoService;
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
                // Alumnos en riesgo: el mismo cálculo del módulo de seguimiento académico
                seguimientoService.resumen(idPeriodo).detalle().stream().filter(SeguimientoEstudianteDto::isEnRiesgo).toList(),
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

    private BigDecimal promedio(List<BigDecimal> valores) {
        if (valores.isEmpty()) {
            return null;
        }
        return valores.stream().reduce(BigDecimal.ZERO, BigDecimal::add)
                .divide(BigDecimal.valueOf(valores.size()), 2, RoundingMode.HALF_UP);
    }
}
