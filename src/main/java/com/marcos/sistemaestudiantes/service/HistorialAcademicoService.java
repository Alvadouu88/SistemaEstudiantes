package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.DetalleHistorialDto;
import com.marcos.sistemaestudiantes.dto.HistorialAcademicoResponseDto;
import com.marcos.sistemaestudiantes.model.Calificacion;
import com.marcos.sistemaestudiantes.model.Seccion;
import com.marcos.sistemaestudiantes.repository.CalificacionRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;

@Service
@Transactional(readOnly = true)
public class HistorialAcademicoService {

    private final CalificacionRepository calificacionRepository;

    public HistorialAcademicoService(CalificacionRepository calificacionRepository) {
        this.calificacionRepository = calificacionRepository;
    }

    public HistorialAcademicoResponseDto obtenerHistorialCompleto(Long estudianteId) {
        List<Calificacion> calificaciones = calificacionRepository.obtenerCalificacionesPorEstudiante(estudianteId);

        List<DetalleHistorialDto> detalles = new ArrayList<>();
        BigDecimal sumaTotal = BigDecimal.ZERO;

        for (Calificacion c : calificaciones) {
            BigDecimal nota = c.getNota();
            BigDecimal peso = c.getEvaluacion().getPesoPorcentaje();

            // Puntaje parcial = nota * peso / 100
            BigDecimal puntajeParcial = nota.multiply(peso)
                    .divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);

            sumaTotal = sumaTotal.add(puntajeParcial);

            Seccion seccion = c.getDetalleMatricula().getSeccion();
            String nombreCurso = seccion.getPlanCurso().getCurso().getNombre();
            String ciclo = String.valueOf(seccion.getPlanCurso().getCiclo());

            detalles.add(new DetalleHistorialDto(
                    nombreCurso,
                    ciclo,
                    c.getEvaluacion().getCodigo(),
                    c.getEvaluacion().getNombre(),
                    nota,
                    peso,
                    puntajeParcial
            ));
        }

        return new HistorialAcademicoResponseDto(detalles, sumaTotal);
    }
}
