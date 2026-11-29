package com.marcos.sistemaestudiantes.service;

import com.marcos.sistemaestudiantes.dto.CambioContrasenaRequestDto;
import com.marcos.sistemaestudiantes.dto.DocenteOpcionDto;
import com.marcos.sistemaestudiantes.dto.UsuarioRequestDto;
import com.marcos.sistemaestudiantes.dto.UsuarioResponseDto;
import com.marcos.sistemaestudiantes.model.Docente;
import com.marcos.sistemaestudiantes.model.Rol;
import com.marcos.sistemaestudiantes.model.Usuario;
import com.marcos.sistemaestudiantes.repository.DocenteRepository;
import com.marcos.sistemaestudiantes.repository.RolRepository;
import com.marcos.sistemaestudiantes.repository.UsuarioRepository;
import org.springframework.dao.DataAccessException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.ZoneId;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;

/**
 * Usuarios del sistema (personal administrativo y docentes). Roles: ADMINISTRADOR y DOCENTE;
 * el rol DOCENTE exige un docente vinculado (lo valida también la BD). Los usuarios no se
 * eliminan porque quedan registrados en matrículas, notas y auditorías: se desactivan.
 */
@Service
@Transactional(readOnly = true)
public class UsuarioService {

    private static final int LARGO_MINIMO_CONTRASENA = 8;

    private final UsuarioRepository usuarioRepository;
    private final RolRepository rolRepository;
    private final DocenteRepository docenteRepository;
    private final PasswordEncoder passwordEncoder;

    public UsuarioService(UsuarioRepository usuarioRepository,
                          RolRepository rolRepository,
                          DocenteRepository docenteRepository,
                          PasswordEncoder passwordEncoder) {
        this.usuarioRepository = usuarioRepository;
        this.rolRepository = rolRepository;
        this.docenteRepository = docenteRepository;
        this.passwordEncoder = passwordEncoder;
    }

    // ==========================================
    // 1. CONSULTAS
    // ==========================================

    public Page<UsuarioResponseDto> listarTodosPaginado(String busqueda, int page, int size) {
        Pageable pageable = PageRequest.of(page, size, Sort.by("id").descending());
        String texto = busqueda == null ? "" : busqueda.trim();

        Page<Usuario> usuarios = texto.isEmpty()
                ? usuarioRepository.findAll(pageable)
                : usuarioRepository.buscar(texto, pageable);
        return usuarios.map(this::toResponseDto);
    }

    public UsuarioResponseDto buscarPorId(Long id) {
        return toResponseDto(obtenerPorId(id));
    }

    // Docentes activos que todavía no tienen usuario
    public List<DocenteOpcionDto> listarDocentesSinUsuario() {
        Set<Long> conUsuario = new HashSet<>(usuarioRepository.idsDocentesConUsuario());
        return docenteRepository.findByActivoTrue().stream()
                .filter(d -> !conUsuario.contains(d.getId()))
                .sorted(Comparator.comparing(Docente::getApellidos).thenComparing(Docente::getNombres))
                .map(d -> new DocenteOpcionDto(d.getId(), d.getCodigo(), nombreDocente(d)))
                .toList();
    }

    public Set<Long> idsDocentesConUsuario() {
        return new HashSet<>(usuarioRepository.idsDocentesConUsuario());
    }

    // ==========================================
    // 2. ALTA, EDICIÓN Y ESTADO
    // ==========================================

    @Transactional
    public UsuarioResponseDto crear(UsuarioRequestDto dto) {
        String nombreUsuario = normalizarNombreUsuario(dto.nombreUsuario());
        if (usuarioRepository.existsByNombreUsuario(nombreUsuario)) {
            throw new IllegalArgumentException("Ya existe un usuario con el nombre: " + nombreUsuario);
        }
        validarContrasena(dto.password());

        Docente docente = obtenerDocenteVinculable(dto.idDocente(), null);
        Set<Rol> roles = obtenerRoles(dto.roles());
        validarRolDocente(roles, docente);

        Usuario usuario = Usuario.builder()
                .nombreUsuario(nombreUsuario)
                .nombreMostrar(dto.nombreMostrar().trim())
                .passwordHash(passwordEncoder.encode(dto.password()))
                .docente(docente)
                .activo(dto.activo() == null || dto.activo())
                .roles(roles)
                .build();
        guardar(usuario);
        return toResponseDto(usuario);
    }

    /**
     * Edita datos, docente y roles. El usuario que hace el cambio no puede quitarse a sí mismo
     * el rol ADMINISTRADOR ni desactivarse, y siempre debe quedar un administrador activo.
     */
    @Transactional
    public UsuarioResponseDto actualizar(Long id, UsuarioRequestDto dto, String usuarioActual) {
        Usuario usuario = obtenerPorId(id);
        String nombreUsuario = normalizarNombreUsuario(dto.nombreUsuario());
        if (usuarioRepository.existsByNombreUsuarioAndIdNot(nombreUsuario, id)) {
            throw new IllegalArgumentException("Ya existe un usuario con el nombre: " + nombreUsuario);
        }

        Docente docente = obtenerDocenteVinculable(dto.idDocente(), id);
        Set<Rol> roles = obtenerRoles(dto.roles());
        validarRolDocente(roles, docente);

        boolean activo = dto.activo() == null || dto.activo();
        boolean quedaAdministrador = activo && roles.stream().anyMatch(r -> "ADMINISTRADOR".equals(r.getCodigo()));
        if (usuario.getNombreUsuario().equals(usuarioActual) && !quedaAdministrador) {
            throw new IllegalArgumentException("No puedes quitarte el rol ADMINISTRADOR ni desactivar tu propio usuario.");
        }
        if (esAdministradorActivo(usuario) && !quedaAdministrador) {
            validarQuedaOtroAdministrador();
        }

        usuario.setNombreUsuario(nombreUsuario);
        usuario.setNombreMostrar(dto.nombreMostrar().trim());
        usuario.setActivo(activo);

        // Orden según los triggers de la BD: primero se vincula el docente nuevo, luego los roles
        // y al final se desvincula (un usuario con rol DOCENTE no puede quedarse sin docente)
        if (docente != null) {
            usuario.setDocente(docente);
            guardar(usuario);
        }
        usuario.getRoles().clear();
        usuario.getRoles().addAll(roles);
        guardar(usuario);
        if (docente == null && usuario.getDocente() != null) {
            usuario.setDocente(null);
            guardar(usuario);
        }

        if (dto.password() != null && !dto.password().isBlank()) {
            validarContrasena(dto.password());
            usuario.setPasswordHash(passwordEncoder.encode(dto.password()));
            guardar(usuario);
        }
        return toResponseDto(usuario);
    }

    @Transactional
    public void cambiarEstado(Long id, boolean activo, String usuarioActual) {
        Usuario usuario = obtenerPorId(id);
        if (!activo) {
            if (usuario.getNombreUsuario().equals(usuarioActual)) {
                throw new IllegalArgumentException("No puedes desactivar tu propio usuario.");
            }
            if (esAdministradorActivo(usuario)) {
                validarQuedaOtroAdministrador();
            }
        }
        usuario.setActivo(activo);
        guardar(usuario);
    }

    // ==========================================
    // 3. CONTRASEÑAS
    // ==========================================

    @Transactional
    public void restablecerContrasena(Long id, String nueva) {
        validarContrasena(nueva);
        Usuario usuario = obtenerPorId(id);
        usuario.setPasswordHash(passwordEncoder.encode(nueva));
        guardar(usuario);
    }

    @Transactional
    public void cambiarContrasenaPropia(String nombreUsuario, CambioContrasenaRequestDto dto) {
        Usuario usuario = usuarioRepository.findByNombreUsuario(nombreUsuario)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el usuario: " + nombreUsuario));

        if (!passwordEncoder.matches(dto.actual(), usuario.getPasswordHash())) {
            throw new IllegalArgumentException("La contraseña actual no es correcta.");
        }
        if (!dto.nueva().equals(dto.confirmacion())) {
            throw new IllegalArgumentException("La confirmación no coincide con la contraseña nueva.");
        }
        if (dto.nueva().equals(dto.actual())) {
            throw new IllegalArgumentException("La contraseña nueva debe ser distinta de la actual.");
        }
        validarContrasena(dto.nueva());
        usuario.setPasswordHash(passwordEncoder.encode(dto.nueva()));
        guardar(usuario);
    }

    // Métodos auxiliares privados
    private Usuario obtenerPorId(Long id) {
        return usuarioRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el usuario con ID: " + id));
    }

    private void guardar(Usuario usuario) {
        try {
            usuarioRepository.saveAndFlush(usuario);
        } catch (DataAccessException e) {
            throw MensajeErrorBd.comoExcepcion(e);
        }
    }

    // Se guarda en minúsculas (la BD lo exige: ck_usuario_nombre_minusculas)
    private String normalizarNombreUsuario(String nombreUsuario) {
        return nombreUsuario == null ? "" : nombreUsuario.trim().toLowerCase(Locale.ROOT);
    }

    private void validarContrasena(String contrasena) {
        if (contrasena == null || contrasena.isBlank()) {
            throw new IllegalArgumentException("La contraseña es obligatoria.");
        }
        if (contrasena.length() < LARGO_MINIMO_CONTRASENA || contrasena.length() > 72) {
            throw new IllegalArgumentException("La contraseña debe tener entre 8 y 72 caracteres.");
        }
        if (!contrasena.matches(".*[A-Za-z].*") || !contrasena.matches(".*\\d.*")) {
            throw new IllegalArgumentException("La contraseña debe combinar letras y números.");
        }
    }

    // Docente activo y sin otro usuario (idUsuario = usuario que se edita, o null al crear)
    private Docente obtenerDocenteVinculable(Long idDocente, Long idUsuario) {
        if (idDocente == null) {
            return null;
        }
        Docente docente = docenteRepository.findById(idDocente)
                .orElseThrow(() -> new IllegalArgumentException("No se encontró el docente con ID: " + idDocente));
        boolean yaVinculado = idUsuario == null
                ? usuarioRepository.existsByDocente_Id(idDocente)
                : usuarioRepository.existsByDocente_IdAndIdNot(idDocente, idUsuario);
        if (yaVinculado) {
            throw new IllegalArgumentException("El docente " + docente.getCodigo() + " ya tiene un usuario.");
        }
        if (!Boolean.TRUE.equals(docente.getActivo())) {
            throw new IllegalArgumentException("El docente " + docente.getCodigo() + " está inactivo.");
        }
        return docente;
    }

    private Set<Rol> obtenerRoles(List<String> codigos) {
        Set<Rol> roles = new HashSet<>();
        for (String codigo : codigos) {
            roles.add(rolRepository.findByCodigo(codigo)
                    .orElseThrow(() -> new IllegalArgumentException("No existe el rol " + codigo + ".")));
        }
        return roles;
    }

    private void validarRolDocente(Set<Rol> roles, Docente docente) {
        boolean esDocente = roles.stream().anyMatch(r -> "DOCENTE".equals(r.getCodigo()));
        if (esDocente && docente == null) {
            throw new IllegalArgumentException("El rol DOCENTE exige vincular el usuario a un docente.");
        }
        if (!esDocente && docente != null) {
            throw new IllegalArgumentException("Un usuario vinculado a un docente debe tener el rol DOCENTE.");
        }
    }

    private boolean esAdministradorActivo(Usuario usuario) {
        return Boolean.TRUE.equals(usuario.getActivo())
                && usuario.getRoles().stream().anyMatch(r -> "ADMINISTRADOR".equals(r.getCodigo()));
    }

    private void validarQuedaOtroAdministrador() {
        if (usuarioRepository.contarAdministradoresActivos() <= 1) {
            throw new IllegalArgumentException("Debe quedar al menos un administrador activo.");
        }
    }

    private String nombreDocente(Docente docente) {
        return docente.getApellidos() + ", " + docente.getNombres();
    }

    private UsuarioResponseDto toResponseDto(Usuario usuario) {
        Docente docente = usuario.getDocente();
        return new UsuarioResponseDto(
                usuario.getId(),
                usuario.getNombreUsuario(),
                usuario.getNombreMostrar(),
                usuario.getActivo(),
                usuario.getRoles().stream().map(Rol::getCodigo).sorted().toList(),
                docente == null ? null : docente.getId(),
                docente == null ? null : docente.getCodigo(),
                docente == null ? null : nombreDocente(docente),
                usuario.getCreadoEn() == null ? null
                        : usuario.getCreadoEn().atZoneSameInstant(ZoneId.systemDefault()).toLocalDateTime());
    }
}
