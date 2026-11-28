package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.MatriculaReporteDto;
import com.marcos.sistemaestudiantes.repository.MatriculaRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Transactional(readOnly = true)
public class MatriculaService {

    private final MatriculaRepository matriculaRepository;

    public MatriculaService(MatriculaRepository matriculaRepository) {
        this.matriculaRepository = matriculaRepository;
    }

    public List<MatriculaReporteDto> obtenerReporte() {
        return matriculaRepository.obtenerReporteMultitabla();
    }
}
