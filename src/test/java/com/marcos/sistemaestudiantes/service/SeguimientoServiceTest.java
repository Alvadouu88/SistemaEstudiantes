package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.SeguimientoEstudianteDto;
import com.marcos.sistemaestudiantes.dto.SeguimientoResumenDto;
import com.marcos.sistemaestudiantes.model.PeriodoAcademico;
import com.marcos.sistemaestudiantes.repository.PeriodoAcademicoRepository;
import com.marcos.sistemaestudiantes.repository.SeguimientoRepository;
import com.marcos.sistemaestudiantes.repository.SeguimientoRepository.DesaprobadoPendiente;
import com.marcos.sistemaestudiantes.repository.SeguimientoRepository.InscripcionSeguimiento;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

/**
 * Reglas del nivel de riesgo (sin BD): cada caso arma las inscripciones de un estudiante
 * y comprueba puntaje, nivel y motivos.
 */
class SeguimientoServiceTest {

    private static final Long PERIODO = 1L;

    private SeguimientoRepository repositorio;
    private SeguimientoService servicio;

    @BeforeEach
    void preparar() {
        repositorio = mock(SeguimientoRepository.class);
        PeriodoAcademicoRepository periodos = mock(PeriodoAcademicoRepository.class);
        PeriodoAcademico periodo = new PeriodoAcademico();
        periodo.setId(PERIODO);
        periodo.setCodigo("2027-1");
        when(periodos.findById(PERIODO)).thenReturn(Optional.of(periodo));
        when(repositorio.desaprobadosPendientes(PERIODO)).thenReturn(List.of());
        servicio = new SeguimientoService(repositorio, periodos);
    }

    @Test
    void sinNotasNiAsistenciaNoHayRiesgo() {
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(curso(1L, "Curso A", null, null, null, 0, 0, 1)));

        SeguimientoEstudianteDto e = unico();
        assertEquals(0, e.puntaje());
        assertEquals("SIN_RIESGO", e.nivel());
        assertTrue(e.motivos().isEmpty());
    }

    @Test
    void promedioDesaprobatorioSumaDosPuntosYEsRiesgoBajo() {
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(curso(1L, "Curso A", "12.5", null, "PENDIENTE", 0, 0, 1)));

        SeguimientoEstudianteDto e = unico();
        assertEquals(2, e.puntaje());
        assertEquals("BAJO", e.nivel());
        assertTrue(e.motivos().get(0).startsWith("Promedio desaprobatorio en Curso A"));
    }

    @Test
    void promedioCriticoYAsistenciaCriticaDanRiesgoAlto() {
        // 6 de 10 clases = 60 %
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(curso(1L, "Curso A", "9.0", null, "PENDIENTE", 10, 6, 1)));

        SeguimientoEstudianteDto e = unico();
        assertEquals(6, e.puntaje());
        assertEquals("ALTO", e.nivel());
        assertEquals(60, e.asistencia());
    }

    @Test
    void asistenciaEnObservacionYSegundaVezSumanUnPuntoCadaUno() {
        // 8 de 10 clases = 80 %, segunda vez en el curso
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(curso(1L, "Curso A", "15.0", null, "PENDIENTE", 10, 8, 2)));

        SeguimientoEstudianteDto e = unico();
        assertEquals(2, e.puntaje());
        assertEquals("BAJO", e.nivel());
        assertEquals(2, e.motivos().size());
    }

    @Test
    void cursoCerradoDesaprobadoSumaTresAunqueElPromedioSea13() {
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(curso(1L, "Curso A", "13.2", (short) 13, "DESAPROBADO", 0, 0, 1)));

        SeguimientoEstudianteDto e = unico();
        assertEquals(3, e.puntaje());
        assertEquals("MEDIO", e.nivel());
        assertEquals("Desaprobó Curso A (13)", e.motivos().get(0));
    }

    @Test
    void cursoAprobadoNoSumaPorElPromedio() {
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(curso(1L, "Curso A", "16.0", (short) 16, "APROBADO", 0, 0, 1)));

        assertEquals("SIN_RIESGO", unico().nivel());
    }

    @Test
    void desaprobadosAnterioresSumanDosCadaUnoHastaTres() {
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(curso(1L, "Curso A", null, null, null, 0, 0, 1)));
        when(repositorio.desaprobadosPendientes(PERIODO)).thenReturn(List.of(
                desaprobado(1L, "C1"), desaprobado(1L, "C2"), desaprobado(1L, "C3"), desaprobado(1L, "C4")));

        SeguimientoEstudianteDto e = unico();
        assertEquals(6, e.puntaje());
        assertEquals("ALTO", e.nivel());
        assertEquals(4, e.desaprobados().size());
        assertEquals("Arrastra 4 cursos desaprobados", e.motivos().get(0));
    }

    @Test
    void unCursoDesaprobadoDosVecesCuentaUnaSola() {
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(curso(1L, "Curso A", null, null, null, 0, 0, 1)));
        when(repositorio.desaprobadosPendientes(PERIODO)).thenReturn(List.of(desaprobado(1L, "C1"), desaprobado(1L, "C1")));

        assertEquals(2, unico().puntaje());
    }

    @Test
    void resumenCuentaPorNivelYOrdenaPorPuntaje() {
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(
                curso(1L, "Curso A", "16.0", null, "PENDIENTE", 0, 0, 1),
                curso(2L, "Curso A", "9.0", null, "PENDIENTE", 10, 5, 1),
                curso(3L, "Curso A", "12.0", null, "PENDIENTE", 0, 0, 1)));

        SeguimientoResumenDto resumen = servicio.resumen(PERIODO);
        assertEquals(3, resumen.estudiantes());
        assertEquals(1, resumen.alto());
        assertEquals(1, resumen.bajo());
        assertEquals(1, resumen.sinRiesgo());
        assertEquals(2, resumen.getEnRiesgo());
        assertEquals(2L, resumen.detalle().get(0).idEstudiante());
    }

    @Test
    void elDocenteSoloVeEstudiantesDeSusSecciones() {
        when(repositorio.inscripciones(PERIODO)).thenReturn(List.of(
                curso(1L, "Curso A", null, null, null, 0, 0, 1),
                curso(2L, "Curso A", null, null, null, 0, 0, 1)));
        // curso() asigna el docente 10 + idEstudiante
        assertEquals(1, servicio.listarDelDocente(PERIODO, 11L).size());
        assertEquals(1L, servicio.listarDelDocente(PERIODO, 11L).get(0).idEstudiante());
    }

    // Métodos auxiliares privados
    private SeguimientoEstudianteDto unico() {
        List<SeguimientoEstudianteDto> detalle = servicio.resumen(PERIODO).detalle();
        assertEquals(1, detalle.size());
        return detalle.get(0);
    }

    private InscripcionSeguimiento curso(Long idEstudiante, String nombreCurso, String promedio, Short notaFinal,
                                         String resultado, int clases, int asistencias, int vez) {
        return new InscripcionSeguimiento(idEstudiante, "EST00" + idEstudiante, "Alumno " + idEstudiante, "ISI-2026",
                idEstudiante, 10 + idEstudiante, "SEC-" + idEstudiante, "C" + idEstudiante, nombreCurso, (short) 1,
                notaFinal, resultado, promedio == null ? null : new BigDecimal(promedio), clases, asistencias, vez);
    }

    private DesaprobadoPendiente desaprobado(Long idEstudiante, String codigoCurso) {
        return new DesaprobadoPendiente(idEstudiante, codigoCurso, "Curso " + codigoCurso, "2026-1", (short) 9);
    }
}
