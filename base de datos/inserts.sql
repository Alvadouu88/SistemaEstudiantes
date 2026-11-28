-- =====================================================
-- 1. INSERTAR 10 DOCENTES
-- =====================================================

INSERT INTO docente (
    codigo,
    tipo_documento,
    numero_documento,
    nombres,
    apellidos,
    correo,
    telefono,
    activo
) VALUES
('DOC001', 'DNI', '90000001', 'Carlos Alberto', 'Ramirez Torres', 'carlos.ramirez@universidad.edu.pe', '900100001', TRUE),
('DOC002', 'DNI', '90000002', 'Maria Elena', 'Flores Quispe', 'maria.flores@universidad.edu.pe', '900100002', TRUE),
('DOC003', 'DNI', '90000003', 'Jorge Luis', 'Mendoza Vargas', 'jorge.mendoza@universidad.edu.pe', '900100003', TRUE),
('DOC004', 'DNI', '90000004', 'Ana Patricia', 'Castillo Rojas', 'ana.castillo@universidad.edu.pe', '900100004', TRUE),
('DOC005', 'DNI', '90000005', 'Luis Fernando', 'Huaman Condori', 'luis.huaman@universidad.edu.pe', '900100005', TRUE),
('DOC006', 'DNI', '90000006', 'Rosa Milagros', 'Gutierrez Paredes', 'rosa.gutierrez@universidad.edu.pe', '900100006', TRUE),
('DOC007', 'DNI', '90000007', 'Miguel Angel', 'Chavez Salas', 'miguel.chavez@universidad.edu.pe', '900100007', TRUE),
('DOC008', 'DNI', '90000008', 'Carmen Isabel', 'Vargas Medina', 'carmen.vargas@universidad.edu.pe', '900100008', TRUE),
('DOC009', 'DNI', '90000009', 'David Enrique', 'Ponce Aguilar', 'david.ponce@universidad.edu.pe', '900100009', TRUE),
('DOC010', 'DNI', '90000010', 'Silvia Beatriz', 'Quispe Mamani', 'silvia.quispe@universidad.edu.pe', '900100010', TRUE);


-- =====================================================
-- 2. INSERTAR 10 ESTUDIANTES
-- =====================================================

INSERT INTO estudiante (
    codigo,
    tipo_documento,
    numero_documento,
    nombres,
    apellidos,
    fecha_nacimiento,
    correo,
    telefono,
    estado
) VALUES
('EST001', 'DNI', '80000001', 'Adrian Mateo', 'Lopez Ramirez', '2004-03-15', 'adrian.lopez@estudiante.edu.pe', '910200001', 'ACTIVO'),
('EST002', 'DNI', '80000002', 'Valeria Sofia', 'Torres Flores', '2005-07-22', 'valeria.torres@estudiante.edu.pe', '910200002', 'ACTIVO'),
('EST003', 'DNI', '80000003', 'Diego Alejandro', 'Quispe Vargas', '2003-11-08', 'diego.quispe@estudiante.edu.pe', '910200003', 'ACTIVO'),
('EST004', 'DNI', '80000004', 'Camila Fernanda', 'Rojas Mendoza', '2004-01-30', 'camila.rojas@estudiante.edu.pe', '910200004', 'ACTIVO'),
('EST005', 'DNI', '80000005', 'Sebastian Andres', 'Castillo Huaman', '2005-05-12', 'sebastian.castillo@estudiante.edu.pe', '910200005', 'ACTIVO'),
('EST006', 'DNI', '80000006', 'Luciana Isabel', 'Paredes Gutierrez', '2004-09-17', 'luciana.paredes@estudiante.edu.pe', '910200006', 'ACTIVO'),
('EST007', 'DNI', '80000007', 'Mateo Gabriel', 'Salas Chavez', '2003-12-04', 'mateo.salas@estudiante.edu.pe', '910200007', 'ACTIVO'),
('EST008', 'DNI', '80000008', 'Daniela Alejandra', 'Medina Vargas', '2005-02-19', 'daniela.medina@estudiante.edu.pe', '910200008', 'ACTIVO'),
('EST009', 'DNI', '80000009', 'Nicolas Eduardo', 'Aguilar Ponce', '2004-06-25', 'nicolas.aguilar@estudiante.edu.pe', '910200009', 'ACTIVO'),
('EST010', 'DNI', '80000010', 'Gabriela Nicole', 'Mamani Quispe', '2003-08-11', 'gabriela.mamani@estudiante.edu.pe', '910200010', 'ACTIVO');


-- =====================================================
-- Ejecutar después de basededatosuniversidad.sql,
-- migracion_01_reglas_academicas.sql y migracion_02_solicitudes_reprogramacion.sql
-- plan de estudio y seccion
-- =========================================================
-- 1. PERIODO ACADÉMICO Y USUARIOS (OCTUBRE 2026)
-- =========================================================
INSERT INTO periodo_academico (codigo, fecha_inicio, fecha_fin, inicio_matricula, fin_matricula, estado)
-- Se crea PLANIFICADO para poder cargar las evaluaciones; luego pasa a EN_CURSO
VALUES ('2026-2', '2026-08-15', '2026-12-20', '2026-07-15', '2026-08-14', 'PLANIFICADO');


-- El hash equivale a la contraseña: 123456
INSERT INTO usuario (id_docente, nombre_usuario, nombre_mostrar, password_hash)
VALUES (1, 'cmendoza', 'Carlos Mendoza', '$2a$10$EblZqNptyYvcLm/VwDCVAuIssG/SQEo8yVjic1qFDE80xQ82XgLqK');

-- Asignar rol de DOCENTE (ID 2) y ADMINISTRADOR (ID 1) al usuario para pasar los filtros de Spring Security
INSERT INTO usuario_rol (id_usuario, id_rol)
VALUES 
    (1, 1),
    (1, 2);


-- =========================================================
-- 2. CONFIGURACIÓN DEL CURSO Y SECCIÓN
-- =========================================================
INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo, estado)
VALUES (1, 1, 1, 'ISI101-A', 30, 'BORRADOR');

-- 2 sesiones semanales de 2 horas
INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin, aula, modalidad)
VALUES 
    (1, 1, '08:00', '10:00', 'Aula 101', 'PRESENCIAL'),
    (1, 3, '08:00', '10:00', 'Aula 101', 'PRESENCIAL');

-- Esquema de evaluaciones del curso en el periodo (debe sumar 100%).
-- Se replica automáticamente en la sección (trg_propagar_evaluacion_curso).
-- Semana 1 = semana que contiene fecha_inicio; sesión 1 = lunes, sesión 2 = miércoles.
INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
VALUES
    (1, 1, 'PC1', 'Práctica Calificada 1', 20.00, 4, 1),
    (1, 1, 'EP', 'Examen Parcial', 30.00, 8, 1),
    (1, 1, 'PC2', 'Práctica Calificada 2', 20.00, 12, 1),
    (1, 1, 'EF', 'Examen Final', 30.00, 16, 1);

-- Abrir sección (dispara la validación fn_validar_apertura_seccion)
UPDATE seccion SET estado = 'ABIERTA' WHERE id_seccion = 1;

-- Con las evaluaciones cargadas, el periodo pasa a EN_CURSO
UPDATE periodo_academico SET estado = 'EN_CURSO' WHERE codigo = '2026-2';


-- =========================================================
-- 3. ESTUDIANTES Y MATRÍCULA
-- =========================================================

INSERT INTO estudiante_plan (id_estudiante, id_plan, fecha_ingreso)
VALUES 
    (1, 1, '2026-08-01'),
    (2, 1, '2026-08-01');

INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, estado, registrado_por)
VALUES 
    (1, 1, '2026-08-10', 'CONFIRMADA', 1),
    (2, 1, '2026-08-10', 'CONFIRMADA', 1);

INSERT INTO detalle_matricula (id_matricula, id_seccion, estado)
VALUES 
    (1, 1, 'INSCRITO'),
    (2, 1, 'INSCRITO');
