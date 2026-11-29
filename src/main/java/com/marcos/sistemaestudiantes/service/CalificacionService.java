package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.AuditoriaNotaDto;
import com.marcos.sistemaestudiantes.dto.NotasAlumnoDto;
import com.marcos.sistemaestudiantes.model.Calificacion;
import com.marcos.sistemaestudiantes.model.CalificacionAuditoria;
import com.marcos.sistemaestudiantes.model.DetalleMatricula;
import com.marcos.sistemaestudiantes.model.Estudiante;
import com.marcos.sistemaestudiantes.model.Evaluacion;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.repository.CalificacionAuditoriaRepository;
import com.marcos.sistemaestudiantes.repository.CalificacionRepository;
import com.marcos.sistemaestudiantes.repository.DetalleMatriculaRepository;
import com.marcos.sistemaestudiantes.repository.EvaluacionRepository;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Registro de notas. La BD valida el plazo (desde la fecha de la evaluación
 * hasta 7 días después); fuera de él solo un administrador con motivo.
 * Cada cambio queda en calificacion_auditoria.
 */
@Service
@Transactional(readOnly = true)
public class CalificacionService {

    private static final String PREFIJO_NOTA = "nota_";
    private static final BigDecimal NOTA_MAXIMA = BigDecimal.valueOf(20);

    private final CalificacionRepository calificacionRepository;
    private final CalificacionAuditoriaRepository auditoriaRepository;
    private final DetalleMatriculaRepository detalleMatriculaRepository;
    private final EvaluacionRepository evaluacionRepository;

    public CalificacionService(CalificacionRepository calificacionRepository,
                               CalificacionAuditoriaRepository auditoriaRepository,
                               DetalleMatriculaRepository detalleMatriculaRepository,
                               EvaluacionRepository evaluacionRepository) {
        this.calificacionRepository = calificacionRepository;
        this.auditoriaRepository = auditoriaRepository;
        this.detalleMatriculaRepository = detalleMatriculaRepository;
        this.evaluacionRepository = evaluacionRepository;
    }

    public List<DetalleMatricula> listarAlumnos(Long idSeccion) {
        return detalleMatriculaRepository.findBySeccion_IdAndEstado(idSeccion, "INSCRITO");
    }

    // Alumnos inscritos con sus notas, ordenados por apellidos (API REST)
    public List<NotasAlumnoDto> listarNotasPorAlumno(Long idSeccion) {
        Map<Long, Map<Long, BigDecimal>> notas = mapaNotas(idSeccion);
        return listarAlumnos(idSeccion).stream()
                .map(d -> {
                    Estudiante e = d.getMatricula().getEstudiantePlan().getEstudiante();
                    return new NotasAlumnoDto(d.getId(), e.getCodigo(), e.getApellidos() + ", " + e.getNombres(),
                            notas.getOrDefault(d.getId(), Map.of()));
                })
                .sorted(Comparator.comparing(NotasAlumnoDto::alumno))
                .toList();
    }

    // idDetalle -> promedio parcial ponderado de las notas registradas (nulo si aún no tiene notas)
    public Map<Long, BigDecimal> promediosParciales(Long idSeccion) {
        Map<Long, BigDecimal> pesos = new HashMap<>();
        for (Evaluacion e : evaluacionRepository.findBySeccionId(idSeccion)) {
            pesos.put(e.getId(), e.getEvaluacionCurso().getPesoPorcentaje());
        }
        Map<Long, BigDecimal> promedios = new HashMap<>();
        mapaNotas(idSeccion).forEach((idDetalle, notas) -> {
            BigDecimal suma = BigDecimal.ZERO;
            BigDecimal pesoTotal = BigDecimal.ZERO;
            for (Map.Entry<Long, BigDecimal> nota : notas.entrySet()) {
                BigDecimal peso = pesos.getOrDefault(nota.getKey(), BigDecimal.ZERO);
                suma = suma.add(nota.getValue().multiply(peso));
                pesoTotal = pesoTotal.add(peso);
            }
            if (pesoTotal.signum() > 0) {
                promedios.put(idDetalle, suma.divide(pesoTotal, 2, RoundingMode.HALF_UP));
            }
        });
        return promedios;
    }

    // idDetalle -> (idEvaluacion -> nota)
    public Map<Long, Map<Long, BigDecimal>> mapaNotas(Long idSeccion) {
        Map<Long, Map<Long, BigDecimal>> notasMap = new HashMap<>();
        for (Calificacion c : calificacionRepository.findByDetalleMatricula_Seccion_Id(idSeccion)) {
            notasMap.computeIfAbsent(c.getDetalleMatricula().getId(), k -> new HashMap<>())
                    .put(c.getEvaluacion().getId(), c.getNota());
        }
        return notasMap;
    }

    /**
     * Docente: registrar una nota nueva no pide motivo; modificar una ya registrada sí
     * (queda en la auditoría que ve el administrador). La BD rechaza lo que esté fuera de plazo.
     */
    @Transactional
    public int guardarComoDocente(Long idSeccion, Map<String, String> formData, Usuario usuario, String motivo) {
        return guardar(idSeccion, formData, usuario, validarMotivoOpcional(motivo), false);
    }

    /**
     * Administrador: puede corregir fuera de plazo indicando el motivo (queda auditado).
     */
    @Transactional
    public int corregirComoAdmin(Long idSeccion, Map<String, String> formData, Usuario usuario, String motivo) {
        if (motivo == null || motivo.isBlank()) {
            throw new IllegalArgumentException("El motivo de la corrección es obligatorio.");
        }
        if (motivo.trim().length() > 250) {
            throw new IllegalArgumentException("El motivo no debe superar los 250 caracteres.");
        }
        return guardar(idSeccion, formData, usuario, motivo.trim(), true);
    }

    public List<AuditoriaNotaDto> listarAuditoria(Long idSeccion) {
        return auditoriaRepository.findByCalificacion_DetalleMatricula_Seccion_IdOrderByRegistradoEnDesc(idSeccion)
                .stream()
                .map(this::toAuditoriaDto)
                .toList();
    }

    // Métodos auxiliares privados
    /**
     * @param motivoEnTodo true (admin): el motivo se guarda en todas las notas;
     *                     false (docente): solo en las modificaciones, donde es obligatorio.
     */
    private int guardar(Long idSeccion, Map<String, String> formData, Usuario usuario, String motivo, boolean motivoEnTodo) {
        int cambios = 0;

        for (Map.Entry<String, String> entry : formData.entrySet()) {
            String valor = entry.getValue() == null ? "" : entry.getValue().trim();
            if (!entry.getKey().startsWith(PREFIJO_NOTA) || valor.isEmpty()) {
                continue;
            }

            String[] partes = entry.getKey().split("_");
            Long idDetalle = Long.parseLong(partes[1]);
            Long idEvaluacion = Long.parseLong(partes[2]);
            BigDecimal nota = convertirNota(valor);

            Calificacion calificacion = calificacionRepository
                    .findByDetalleMatricula_IdAndEvaluacion_Id(idDetalle, idEvaluacion)
                    .orElse(null);

            // Guardar la misma nota no es un cambio
            if (calificacion != null && calificacion.getNota().compareTo(nota) == 0) {
                continue;
            }

            boolean esModificacion = calificacion != null;

            if (esModificacion && motivo == null) {
                throw new IllegalArgumentException("Indica el motivo del cambio: estás modificando una nota ya registrada.");
            }

            if (!esModificacion) {
                calificacion = new Calificacion();
                calificacion.setDetalleMatricula(obtenerDetalle(idDetalle, idSeccion));
                calificacion.setEvaluacion(obtenerEvaluacion(idEvaluacion, idSeccion));
            }

            calificacion.setNota(nota);
            calificacion.setRegistradoPor(usuario);
            calificacion.setMotivoCambio(esModificacion || motivoEnTodo ? motivo : null);

            try {
                calificacionRepository.saveAndFlush(calificacion);
            } catch (DataAccessException e) {
                throw MensajeErrorBd.comoExcepcion(e);
            }
            cambios++;
        }

        return cambios;
    }

    private String validarMotivoOpcional(String motivo) {
        if (motivo == null || motivo.isBlank()) {
            return null;
        }
        if (motivo.trim().length() > 250) {
            throw new IllegalArgumentException("El motivo no debe superar los 250 caracteres.");
        }
        return motivo.trim();
    }

    private BigDecimal convertirNota(String valor) {
        BigDecimal nota;
        try {
            nota = new BigDecimal(valor.replace(',', '.'));
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("La nota \"" + valor + "\" no es un número válido.");
        }
        if (nota.signum() < 0 || nota.compareTo(NOTA_MAXIMA) > 0) {
            throw new IllegalArgumentException("Las notas deben estar entre 0 y 20.");
        }
        return nota;
    }

    private DetalleMatricula obtenerDetalle(Long idDetalle, Long idSeccion) {
        DetalleMatricula detalle = detalleMatriculaRepository.findById(idDetalle)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró la inscripción con ID: " + idDetalle));
        if (!detalle.getSeccion().getId().equals(idSeccion)) {
            throw new IllegalArgumentException("El estudiante no pertenece a esta sección.");
        }
        return detalle;
    }

    private Evaluacion obtenerEvaluacion(Long idEvaluacion, Long idSeccion) {
        return evaluacionRepository.findByIdAndSeccion_Id(idEvaluacion, idSeccion)
                .orElseThrow(() -> new IllegalArgumentException("La evaluación no pertenece a esta sección."));
    }

    private AuditoriaNotaDto toAuditoriaDto(CalificacionAuditoria auditoria) {
        Calificacion calificacion = auditoria.getCalificacion();
        Estudiante estudiante = calificacion.getDetalleMatricula().getMatricula().getEstudiantePlan().getEstudiante();
        return new AuditoriaNotaDto(
                auditoria.getRegistradoEn().atZoneSameInstant(ZoneId.systemDefault()).toLocalDateTime(),
                estudiante.getApellidos() + ", " + estudiante.getNombres(),
                calificacion.getEvaluacion().getEvaluacionCurso().getCodigo(),
                auditoria.getNotaAnterior(),
                auditoria.getNotaNueva(),
                auditoria.getUsuario().getNombreMostrar(),
                auditoria.getMotivo(),
                auditoria.getFueraDePlazo()
        );
    }
}
