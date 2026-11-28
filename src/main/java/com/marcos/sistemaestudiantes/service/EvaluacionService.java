package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.EvaluacionSeccionDto;
import com.marcos.sistemaestudiantes.model.EvaluacionSeccionVista;
import com.marcos.sistemaestudiantes.repository.EvaluacionSeccionVistaRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Evaluaciones de una sección con su fecha calculada (y reprogramada, si se aprobó una solicitud).
 */
@Service
@Transactional(readOnly = true)
public class EvaluacionService {

    private final EvaluacionSeccionVistaRepository vistaRepository;

    public EvaluacionService(EvaluacionSeccionVistaRepository vistaRepository) {
        this.vistaRepository = vistaRepository;
    }

    public List<EvaluacionSeccionDto> listarPorSeccion(Long idSeccion) {
        return vistaRepository.findByIdSeccionOrderByFechaEfectivaAscCodigoAsc(idSeccion).stream()
                .map(this::toDto)
                .toList();
    }

    // Métodos auxiliares privados
    private EvaluacionSeccionDto toDto(EvaluacionSeccionVista vista) {
        return new EvaluacionSeccionDto(
                vista.getId(),
                vista.getCodigo(),
                vista.getNombre(),
                vista.getPesoPorcentaje(),
                vista.getSemana(),
                vista.getSesion(),
                vista.getFechaProgramada(),
                vista.getFechaReprogramada(),
                vista.getMotivoReprogramacion(),
                vista.getFechaEfectiva(),
                vista.getFechaLimiteNotas()
        );
    }
}
