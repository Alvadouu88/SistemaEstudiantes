-- =========================================================
-- DATOS COMPLETOS DEL SISTEMA (Khipu)
--
-- Todos los datos para probar el sistema como si ya estuviera en uso:
-- los que ya existían (inserts.sql, escenario de matrícula y lo creado desde la app)
-- y datos de demostración generados.
--
-- Ejecutar sobre una BD RECIÉN CREADA con el esquema:
--   basededatosuniversidad.sql -> datos_completos.sql
--
-- * Catálogo: roles (ADMINISTRADOR, DOCENTE), la carrera y malla de Ingeniería de Sistemas e
--   Informática (ISI-2026) y las mallas de docs/: Ingeniería Electrónica, Ingeniería Civil, Economía,
--   Contabilidad e Ingeniería Industrial. Los cursos compartidos no se duplican: las mallas nuevas
--   reutilizan los de ISI y los nuevos usan el prefijo de su carrera o GEN si aparecen en varias.
--   Prerrequisitos: "X n" exige "X n-1" en el mismo plan (Inglés 2 <- Inglés 1, Cálculo 2 <- Cálculo 1…).
-- * Personas: 30 docentes (DOC001–DOC030) y 154 estudiantes (EST001–EST154). Los nuevos forman
--   promociones de 6 estudiantes por carrera con ingreso en 2025-1, 2025-2, 2026-1 y 2026-2.
-- * Usuarios: cmendoza (administrador y docente), un usuario por docente y jperez (inactivo).
--   Contraseña de todos: 123456. El usuario admin lo crea la app desde .env.
-- * Periodos: 2025-1, 2025-2 y 2026-1 cerrados; 2026-2 en curso; 2027-1 planificado con la matrícula abierta.
-- * Secciones con horarios sin cruces dentro de cada ciclo, docentes sin choques de horario,
--   matrículas que respetan cupo, cruces y prerrequisitos (los desaprobados recuperan el curso
--   cuando se dicta), notas de todas las evaluaciones ya vencidas, asistencia del periodo en curso
--   y solicitudes de reprogramación.
-- * Las notas de periodos pasados se cargan como históricas: se desactivan solo durante esa carga
--   los triggers de plazo y de auditoría de calificacion (se vuelven a activar al terminar). Cupo,
--   cruces, prerrequisitos, ventanas de matrícula y demás reglas se validan normalmente.
-- * Fecha de referencia: fines de noviembre de 2026 (2026-2 en curso). Las notas, la asistencia y
--   las solicitudes se generan hasta la fecha en que se ejecute el script.
--
-- Contenido generado: 275 cursos (206 fuera de ISI), 336 cursos en las 5 mallas nuevas, 43 prerrequisitos, 20 docentes nuevos, 144 estudiantes nuevos
-- =========================================================

\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

SELECT setseed(0.2026);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM rol) OR EXISTS (SELECT 1 FROM docente) OR EXISTS (SELECT 1 FROM periodo_academico) THEN
        RAISE EXCEPTION 'La BD ya tiene datos: datos_completos.sql se ejecuta sobre una BD recién creada.';
    END IF;
END;
$$;


-- =========================================================
-- 1. CATÁLOGO: CARRERAS, PLANES, CURSOS Y MALLAS
-- =========================================================

INSERT INTO rol (codigo, nombre)
VALUES
    ('ADMINISTRADOR', 'Administrador'),
    ('DOCENTE', 'Docente');

INSERT INTO carrera (codigo, nombre)
VALUES
    ('ISI', 'Ingeniería de Sistemas e Informática'),
    ('ELE', 'Ingeniería Electrónica'),
    ('CIV', 'Ingeniería Civil'),
    ('ECO', 'Economía'),
    ('CON', 'Contabilidad'),
    ('IND', 'Ingeniería Industrial');

INSERT INTO plan_estudio (id_carrera, codigo, nombre, cantidad_ciclos, estado)
SELECT c.id_carrera, v.codigo, v.nombre, 10, 'BORRADOR'
FROM (VALUES
    ('ISI', 'ISI-2026', 'Plan de estudios de Ingeniería de Sistemas e Informática'),
    ('ELE', 'ELE-2026', 'Plan de estudios de Ingeniería Electrónica'),
    ('CIV', 'CIV-2026', 'Plan de estudios de Ingeniería Civil'),
    ('ECO', 'ECO-2026', 'Plan de estudios de Economía'),
    ('CON', 'CON-2026', 'Plan de estudios de Contabilidad'),
    ('IND', 'IND-2026', 'Plan de estudios de Ingeniería Industrial')
) AS v(carrera, codigo, nombre)
JOIN carrera c ON c.codigo = v.carrera;

-- Catálogo de cursos (los de ISI y los de las mallas nuevas que no estaban en él)
INSERT INTO curso (codigo, nombre, tipo)
VALUES
    ('ISI001', 'Introducción a la Vida Universitaria', 'OBLIGATORIO'),
    ('ISI002', 'Individuo y Medio Ambiente', 'OBLIGATORIO'),
    ('ISI003', 'Inglés 1', 'OBLIGATORIO'),
    ('ISI004', 'Comprensión y Redacción de Textos 1', 'OBLIGATORIO'),
    ('ISI005', 'Principios de Algoritmos', 'OBLIGATORIO'),
    ('ISI006', 'Matemática 1', 'OBLIGATORIO'),
    ('ISI007', 'Introducción a las TIC', 'OBLIGATORIO'),
    ('ISI008', 'Inglés 2', 'OBLIGATORIO'),
    ('ISI009', 'Comprensión y Redacción de Textos 2', 'OBLIGATORIO'),
    ('ISI010', 'Matemática 2', 'OBLIGATORIO'),
    ('ISI011', 'Matemática Discreta', 'OBLIGATORIO'),
    ('ISI012', 'Problemas y Desafíos en el Perú Actual', 'OBLIGATORIO'),
    ('ISI013', 'Estadística Descriptiva y Probabilidades', 'OBLIGATORIO'),
    ('ISI014', 'Cálculo 1', 'OBLIGATORIO'),
    ('ISI015', 'Inglés 3', 'OBLIGATORIO'),
    ('ISI016', 'Ciudadanía y Reflexión Ética', 'OBLIGATORIO'),
    ('ISI017', 'Taller de Programación', 'OBLIGATORIO'),
    ('ISI018', 'Estadística Inferencial', 'OBLIGATORIO'),
    ('ISI019', 'Mecánica Clásica', 'OBLIGATORIO'),
    ('ISI020', 'Laboratorio de Mecánica Clásica', 'OBLIGATORIO'),
    ('ISI021', 'Inglés 4', 'OBLIGATORIO'),
    ('ISI022', 'Investigación Académica', 'OBLIGATORIO'),
    ('ISI023', 'Programación Orientada a Objetos', 'OBLIGATORIO'),
    ('ISI024', 'Base de Datos', 'OBLIGATORIO'),
    ('ISI025', 'Análisis y Diseño de Algoritmos', 'OBLIGATORIO'),
    ('ISI026', 'Cálculo 2', 'OBLIGATORIO'),
    ('ISI027', 'Fundamentos de Electromagnetismo', 'OBLIGATORIO'),
    ('ISI028', 'Laboratorio de Fundamentos de Electromagnetismo', 'OBLIGATORIO'),
    ('ISI029', 'Taller de Programación Web', 'OBLIGATORIO'),
    ('ISI030', 'Sistemas Operativos', 'OBLIGATORIO'),
    ('ISI031', 'Algoritmos y Estructuras de Datos', 'OBLIGATORIO'),
    ('ISI032', 'Redes y Comunicación de Datos 1', 'OBLIGATORIO'),
    ('ISI033', 'Herramientas Informáticas para la Toma de Decisiones', 'OBLIGATORIO'),
    ('ISI034', 'Diseño de Patrones', 'OBLIGATORIO'),
    ('ISI035', 'Base de Datos 2', 'OBLIGATORIO'),
    ('ISI036', 'Gestión de Proyectos', 'OBLIGATORIO'),
    ('ISI037', 'Análisis y Diseño de Sistemas de Información', 'OBLIGATORIO'),
    ('ISI038', 'Curso Integrador 1: Sistemas - Software', 'OBLIGATORIO'),
    ('ISI039', 'Java Script Avanzado', 'OBLIGATORIO'),
    ('ISI040', 'Marcos de Desarrollo Web', 'OBLIGATORIO'),
    ('ISI041', 'Hoja de Estilo en Cascada Avanzado', 'OBLIGATORIO'),
    ('ISI042', 'Administración y Organización de Empresas', 'OBLIGATORIO'),
    ('ISI043', 'Seguridad Informática', 'OBLIGATORIO'),
    ('ISI044', 'Lenguajes de Programación', 'OBLIGATORIO'),
    ('ISI045', 'Teoría de Sistemas', 'OBLIGATORIO'),
    ('ISI046', 'Diseño de Productos y Servicios', 'OBLIGATORIO'),
    ('ISI047', 'Desarrollo Web Integrado', 'OBLIGATORIO'),
    ('ISI048', 'Herramientas de Desarrollo', 'OBLIGATORIO'),
    ('ISI049', 'Liderazgo y Gestión de Equipos', 'OBLIGATORIO'),
    ('ISI050', 'Innovación y Transformación Digital', 'OBLIGATORIO'),
    ('ISI051', 'Diseño e Implementación de Arquitectura Empresarial', 'OBLIGATORIO'),
    ('ISI052', 'Herramientas de Prototipado', 'OBLIGATORIO'),
    ('ISI053', 'Gestión del Servicio TI', 'OBLIGATORIO'),
    ('ISI054', 'Inteligencia de Negocios', 'OBLIGATORIO'),
    ('ISI055', 'Herramientas para la Comunicación Efectiva', 'OBLIGATORIO'),
    ('ISI056', 'Negociación y Narrativa', 'OBLIGATORIO'),
    ('ISI057', 'Curso Integrador 2: Sistemas', 'OBLIGATORIO'),
    ('ISI058', 'Interacción Hombre Máquina', 'OBLIGATORIO'),
    ('ISI059', 'Planeamiento Estratégico de las TICs', 'OBLIGATORIO'),
    ('ISI060', 'Formación para la Investigación - Sistemas', 'OBLIGATORIO'),
    ('ISI061', 'Sistemas de Información Empresarial', 'OBLIGATORIO'),
    ('ISI062', 'Gestión del Conocimiento', 'OBLIGATORIO'),
    ('ISI063', 'Taller de Investigación - Sistemas', 'OBLIGATORIO'),
    ('ISI064', 'Herramientas de Desarrollo Profesional - TIC', 'OBLIGATORIO'),
    ('ISI065', 'Ética Profesional', 'OBLIGATORIO'),
    ('ISI066', 'Formación para la Empleabilidad', 'OBLIGATORIO'),
    ('ISI067', 'Servicios Cloud', 'OBLIGATORIO'),
    ('ISI068', 'Ingeniería Económica', 'OBLIGATORIO'),
    ('ISI069', 'Electivo 1', 'ELECTIVO'),
    ('GEN001', 'Química General', 'OBLIGATORIO'),
    ('GEN002', 'Laboratorio de Química General', 'OBLIGATORIO'),
    ('GEN003', 'Dibujo para Ingeniería', 'OBLIGATORIO'),
    ('ELE001', 'Programación Estructurada Aplicada', 'OBLIGATORIO'),
    ('ELE002', 'Programación Avanzada', 'OBLIGATORIO'),
    ('ELE003', 'Circuitos Lógicos Digitales', 'OBLIGATORIO'),
    ('ELE004', 'Análisis de Circuitos en Corriente Continua', 'OBLIGATORIO'),
    ('GEN004', 'Cálculo Avanzado para Ingeniería', 'OBLIGATORIO'),
    ('ELE005', 'Dispositivos y Circuitos Electrónicos', 'OBLIGATORIO'),
    ('ELE006', 'Microcontroladores', 'OBLIGATORIO'),
    ('ELE007', 'Programación de Computadoras', 'OBLIGATORIO'),
    ('GEN005', 'Cálculo para la Toma de Decisiones', 'OBLIGATORIO'),
    ('ELE008', 'Redes y Comunicación de Datos 2', 'OBLIGATORIO'),
    ('ELE009', 'Teoría de Campos Electromagnéticos', 'OBLIGATORIO'),
    ('ELE010', 'Series y Transformadas', 'OBLIGATORIO'),
    ('ELE011', 'Curso Integrador 1: Diseño Electrónico', 'OBLIGATORIO'),
    ('ELE012', 'Circuitos Electrónicos Amplificadores', 'OBLIGATORIO'),
    ('ELE013', 'Arquitectura del Procesador Digital de Señales', 'OBLIGATORIO'),
    ('ELE014', 'Análisis de Circuitos en Corriente Alterna', 'OBLIGATORIO'),
    ('ELE015', 'Diseño Electrónico Digital', 'OBLIGATORIO'),
    ('ELE016', 'Sistemas de Control Continuo', 'OBLIGATORIO'),
    ('ELE017', 'Instrumentación Industrial', 'OBLIGATORIO'),
    ('ELE018', 'Circuito de Radio y Alta Frecuencia', 'OBLIGATORIO'),
    ('ELE019', 'Máquinas Eléctricas Estáticas y Rotativas', 'OBLIGATORIO'),
    ('ELE020', 'Sistemas de Comunicaciones Ópticas - Electrónicas', 'OBLIGATORIO'),
    ('ELE021', 'Controlador Lógico Programable PLC', 'OBLIGATORIO'),
    ('ELE022', 'Dispositivos Electrónicos para Alta Tensión', 'OBLIGATORIO'),
    ('ELE023', 'Procesamiento Digital de Señales', 'OBLIGATORIO'),
    ('ELE024', 'Sistema de Comunicación Analógica', 'OBLIGATORIO'),
    ('ELE025', 'Sistemas de Comunicación Digital', 'OBLIGATORIO'),
    ('ELE026', 'Sistemas de Control Discreto', 'OBLIGATORIO'),
    ('ELE027', 'Curso Integrador 2 - Electrónica', 'OBLIGATORIO'),
    ('ELE028', 'Antenas y Propagación', 'OBLIGATORIO'),
    ('ELE029', 'Formación para la Investigación - Electrónica', 'OBLIGATORIO'),
    ('ELE030', 'Procesamiento Digital de Imágenes y Visión Artificial', 'OBLIGATORIO'),
    ('ELE031', 'Inteligencia Artificial para Ingeniería', 'OBLIGATORIO'),
    ('ELE032', 'Taller de Investigación - Electrónica', 'OBLIGATORIO'),
    ('ELE033', 'Ingeniería de Control Industrial', 'OBLIGATORIO'),
    ('ELE034', 'Microondas y Comunicación Satelital', 'OBLIGATORIO'),
    ('ELE035', 'Controladores de Alta Tensión', 'OBLIGATORIO'),
    ('CIV001', 'Planos y Metrados de Obras de Construcción', 'OBLIGATORIO'),
    ('CIV002', 'Geología', 'OBLIGATORIO'),
    ('CIV003', 'Topografía - Ingeniería Civil', 'OBLIGATORIO'),
    ('CIV004', 'Estática', 'OBLIGATORIO'),
    ('GEN006', 'Fluidos y Termodinámica', 'OBLIGATORIO'),
    ('CIV005', 'Materiales de Construcción', 'OBLIGATORIO'),
    ('GEN007', 'Laboratorio de Fluidos y Termodinámica', 'OBLIGATORIO'),
    ('CIV006', 'Laboratorio de Materiales de Construcción', 'OBLIGATORIO'),
    ('CIV007', 'Fundamentos de Dinámica', 'OBLIGATORIO'),
    ('CIV008', 'Geomática', 'OBLIGATORIO'),
    ('CIV009', 'Construcción', 'OBLIGATORIO'),
    ('CIV010', 'Tecnología del Concreto', 'OBLIGATORIO'),
    ('CIV011', 'Elasticidad y Resistencia de Materiales', 'OBLIGATORIO'),
    ('CIV012', 'Mecánica de Fluidos', 'OBLIGATORIO'),
    ('CIV013', 'Herramientas de Desarrollo Profesional - Civil', 'OBLIGATORIO'),
    ('CIV014', 'Mecánica de Suelos', 'OBLIGATORIO'),
    ('CIV015', 'Curso Integrador 1 - Civil', 'OBLIGATORIO'),
    ('CIV016', 'Laboratorio de Elasticidad y Resistencia de Materiales', 'OBLIGATORIO'),
    ('CIV017', 'Laboratorio de Mecánica de Fluidos', 'OBLIGATORIO'),
    ('CIV018', 'Ingeniería Geotécnica', 'OBLIGATORIO'),
    ('CIV019', 'Modelado de Información de Edificaciones - BIM', 'OBLIGATORIO'),
    ('CIV020', 'Instalaciones en Edificaciones', 'OBLIGATORIO'),
    ('CIV021', 'Hidráulica de Canales', 'OBLIGATORIO'),
    ('CIV022', 'Ingeniería de Carreteras', 'OBLIGATORIO'),
    ('CIV023', 'Análisis Estructural 1', 'OBLIGATORIO'),
    ('CIV024', 'Laboratorio de Hidráulica de Canales', 'OBLIGATORIO'),
    ('CIV025', 'Seminario de Ingeniería Civil', 'OBLIGATORIO'),
    ('CIV026', 'Mecánica de Suelos Aplicada', 'OBLIGATORIO'),
    ('CIV027', 'Estimación de Costos y Planificación de Obra', 'OBLIGATORIO'),
    ('CIV028', 'Hidrología Aplicada', 'OBLIGATORIO'),
    ('CIV029', 'Administración y Organización de Empresas Constructoras', 'OBLIGATORIO'),
    ('CIV030', 'Construcción de Carreteras', 'OBLIGATORIO'),
    ('CIV031', 'Análisis Estructural 2', 'OBLIGATORIO'),
    ('CIV032', 'Gestión de Proyectos de Construcción', 'OBLIGATORIO'),
    ('CIV033', 'Pavimentos', 'OBLIGATORIO'),
    ('CIV034', 'Ingeniería de los Recursos Hidráulicos', 'OBLIGATORIO'),
    ('CIV035', 'Sistema Integrado de Gestión en la Construcción', 'OBLIGATORIO'),
    ('CIV036', 'Ingeniería de Cimentaciones', 'OBLIGATORIO'),
    ('CIV037', 'Formación para la Investigación - Civil', 'OBLIGATORIO'),
    ('CIV038', 'Concreto Armado', 'OBLIGATORIO'),
    ('CIV039', 'Gestión de Proyectos de Inversión Pública', 'OBLIGATORIO'),
    ('CIV040', 'Taller de Investigación - Civil', 'OBLIGATORIO'),
    ('CIV041', 'Ingeniería Sismorresistente', 'OBLIGATORIO'),
    ('CIV042', 'Curso Integrador 2 - Civil', 'OBLIGATORIO'),
    ('GEN008', 'Electivo 2', 'ELECTIVO'),
    ('GEN009', 'Electivo 3', 'ELECTIVO'),
    ('ECO001', 'Introducción a la Economía', 'OBLIGATORIO'),
    ('GEN010', 'Matemática para los Negocios 1', 'OBLIGATORIO'),
    ('GEN011', 'Matemática para los Negocios 2', 'OBLIGATORIO'),
    ('ECO002', 'Historia del Pensamiento Económico', 'OBLIGATORIO'),
    ('ECO003', 'Lógica', 'OBLIGATORIO'),
    ('ECO004', 'Gestión General', 'OBLIGATORIO'),
    ('ECO005', 'Matemática para Economistas 1', 'OBLIGATORIO'),
    ('GEN012', 'Derecho Empresarial', 'OBLIGATORIO'),
    ('ECO006', 'Fundamentos de Contabilidad', 'OBLIGATORIO'),
    ('GEN013', 'Estadística Aplicada para los Negocios', 'OBLIGATORIO'),
    ('ECO007', 'Matemática para Economistas 2', 'OBLIGATORIO'),
    ('ECO008', 'Microeconomía 1', 'OBLIGATORIO'),
    ('GEN014', 'Matemática Financiera', 'OBLIGATORIO'),
    ('ECO009', 'Contabilidad Financiera', 'OBLIGATORIO'),
    ('GEN015', 'Informática Aplicada', 'OBLIGATORIO'),
    ('ECO010', 'Microeconomía 2', 'OBLIGATORIO'),
    ('ECO011', 'Macroeconomía 1', 'OBLIGATORIO'),
    ('ECO012', 'Contabilidad Gerencial y de Costos', 'OBLIGATORIO'),
    ('ECO013', 'Macroeconomía 2', 'OBLIGATORIO'),
    ('ECO014', 'Inferencia Estadística', 'OBLIGATORIO'),
    ('ECO015', 'Derecho y Economía', 'OBLIGATORIO'),
    ('ECO016', 'Curso Integrador en Administración y Negocios', 'OBLIGATORIO'),
    ('ECO017', 'Finanzas Corporativas 1', 'OBLIGATORIO'),
    ('ECO018', 'Organización Industrial', 'OBLIGATORIO'),
    ('ECO019', 'Econometría 1', 'OBLIGATORIO'),
    ('ECO020', 'Economía del Comportamiento', 'OBLIGATORIO'),
    ('ECO021', 'Economía Internacional', 'OBLIGATORIO'),
    ('ECO022', 'Teoría Monetaria', 'OBLIGATORIO'),
    ('ECO023', 'Finanzas Corporativas 2', 'OBLIGATORIO'),
    ('ECO024', 'Teoría de la Regulación', 'OBLIGATORIO'),
    ('ECO025', 'Econometría 2', 'OBLIGATORIO'),
    ('ECO026', 'Instrumentos de Inversión', 'OBLIGATORIO'),
    ('ECO027', 'Análisis de Datos 1', 'OBLIGATORIO'),
    ('ECO028', 'Economía del Desarrollo', 'OBLIGATORIO'),
    ('ECO029', 'Formación para la Investigación - Economía', 'OBLIGATORIO'),
    ('ECO030', 'Curso Integrador en Economía', 'OBLIGATORIO'),
    ('ECO031', 'Economía Pública', 'OBLIGATORIO'),
    ('ECO032', 'Formulación y Evaluación de Proyectos de Inversión', 'OBLIGATORIO'),
    ('ECO033', 'Análisis de Datos 2', 'OBLIGATORIO'),
    ('ECO034', 'Taller de Investigación - Economía', 'OBLIGATORIO'),
    ('ECO035', 'Ética Profesional y Responsabilidad Social', 'OBLIGATORIO'),
    ('ECO036', 'Dirección Financiera', 'OBLIGATORIO'),
    ('ECO037', 'Habilidades Gerenciales', 'OBLIGATORIO'),
    ('ECO038', 'Dirección Estratégica', 'OBLIGATORIO'),
    ('CON001', 'Introducción a la Administración', 'OBLIGATORIO'),
    ('CON002', 'Introducción a la Contabilidad', 'OBLIGATORIO'),
    ('CON003', 'Gestión del Potencial Humano y Estrategias', 'OBLIGATORIO'),
    ('CON004', 'Ciclo Contable', 'OBLIGATORIO'),
    ('CON005', 'Desarrollo de Habilidades Personales', 'OBLIGATORIO'),
    ('CON006', 'Contabilidad de Sociedades', 'OBLIGATORIO'),
    ('CON007', 'Legislación Comercial y Laboral', 'OBLIGATORIO'),
    ('CON008', 'Estados Financieros', 'OBLIGATORIO'),
    ('CON009', 'Microeconomía y Macroeconomía', 'OBLIGATORIO'),
    ('CON010', 'Contabilidad de MYPES', 'OBLIGATORIO'),
    ('CON011', 'Legislación Tributaria', 'OBLIGATORIO'),
    ('CON012', 'Análisis de la Información Financiera', 'OBLIGATORIO'),
    ('CON013', 'Costos Comerciales y de Servicios', 'OBLIGATORIO'),
    ('CON014', 'Curso Integrador 1: Contabilidad', 'OBLIGATORIO'),
    ('CON015', 'Gestión Financiera', 'OBLIGATORIO'),
    ('CON016', 'Tributación Empresarial', 'OBLIGATORIO'),
    ('CON017', 'Costos Industriales', 'OBLIGATORIO'),
    ('CON018', 'Normas Internacionales de Información Financiera', 'OBLIGATORIO'),
    ('CON019', 'Contabilidad Informática', 'OBLIGATORIO'),
    ('CON020', 'Control Interno', 'OBLIGATORIO'),
    ('CON021', 'Emprendimiento de Nuevos Negocios', 'OBLIGATORIO'),
    ('CON022', 'Gestión Financiera Avanzada', 'OBLIGATORIO'),
    ('CON023', 'Tributación Aduanera y Empresarial', 'OBLIGATORIO'),
    ('CON024', 'Gestión de Costos', 'OBLIGATORIO'),
    ('CON025', 'Contabilidad Gubernamental', 'OBLIGATORIO'),
    ('CON026', 'Banca y Seguros', 'OBLIGATORIO'),
    ('CON027', 'Mercado de Capitales', 'OBLIGATORIO'),
    ('CON028', 'Auditoría Financiera 1', 'OBLIGATORIO'),
    ('CON029', 'Análisis de Datos', 'OBLIGATORIO'),
    ('CON030', 'Impacto Tributario de las NIIF', 'OBLIGATORIO'),
    ('CON031', 'Curso Integrador 2: Contabilidad', 'OBLIGATORIO'),
    ('CON032', 'Auditoría Financiera 2', 'OBLIGATORIO'),
    ('CON033', 'Finanzas Corporativas', 'OBLIGATORIO'),
    ('CON034', 'ERP - Planificación Recursos Empresariales', 'OBLIGATORIO'),
    ('CON035', 'Formación para la Investigación - Contabilidad', 'OBLIGATORIO'),
    ('CON036', 'Ética Profesional - CC', 'OBLIGATORIO'),
    ('CON037', 'Contabilidad Internacional', 'OBLIGATORIO'),
    ('CON038', 'Costos Estratégicos', 'OBLIGATORIO'),
    ('CON039', 'Gerencia y Estrategia', 'OBLIGATORIO'),
    ('CON040', 'Taller de Investigación - Contabilidad', 'OBLIGATORIO'),
    ('CON041', 'Auditoría Gubernamental', 'OBLIGATORIO'),
    ('IND001', 'Introducción a la Ingeniería Industrial', 'OBLIGATORIO'),
    ('IND002', 'Química Industrial', 'OBLIGATORIO'),
    ('IND003', 'Economía General - IND', 'OBLIGATORIO'),
    ('IND004', 'Operaciones Unitarias y Procesos Industriales', 'OBLIGATORIO'),
    ('IND005', 'Ergonomía y Estudio del Trabajo', 'OBLIGATORIO'),
    ('IND006', 'Procesos para Ingeniería', 'OBLIGATORIO'),
    ('IND007', 'Contabilidad General', 'OBLIGATORIO'),
    ('IND008', 'Laboratorio de Ergonomía y Estudio del Trabajo', 'OBLIGATORIO'),
    ('IND009', 'Costos y Presupuestos', 'OBLIGATORIO'),
    ('IND010', 'Gestión por Procesos', 'OBLIGATORIO'),
    ('IND011', 'Gestión de Personas', 'OBLIGATORIO'),
    ('IND012', 'Disposición de Planta', 'OBLIGATORIO'),
    ('IND013', 'Teoría de Decisiones', 'OBLIGATORIO'),
    ('IND014', 'Curso Integrador 1 - Escuela de Industrial', 'OBLIGATORIO'),
    ('IND015', 'Investigación Operativa', 'OBLIGATORIO'),
    ('IND016', 'Gestión de Operaciones', 'OBLIGATORIO'),
    ('IND017', 'Marketing', 'OBLIGATORIO'),
    ('IND018', 'Herramientas de Calidad', 'OBLIGATORIO'),
    ('IND019', 'Tecnología Industrial', 'OBLIGATORIO'),
    ('IND020', 'Herramientas de Desarrollo Profesional - Industrial', 'OBLIGATORIO'),
    ('IND021', 'Planeamiento y Control de Operaciones', 'OBLIGATORIO'),
    ('IND022', 'Sistemas de Gestión de Calidad', 'OBLIGATORIO'),
    ('IND023', 'Logística', 'OBLIGATORIO'),
    ('IND024', 'Gestión de la Innovación', 'OBLIGATORIO'),
    ('IND025', 'Planeamiento Estratégico', 'OBLIGATORIO'),
    ('IND026', 'Seguridad y Salud Ocupacional', 'OBLIGATORIO'),
    ('IND027', 'Simulación', 'OBLIGATORIO'),
    ('IND028', 'Formación para la Investigación - Industrial', 'OBLIGATORIO'),
    ('IND029', 'Formulación y Evaluación de Proyectos', 'OBLIGATORIO'),
    ('IND030', 'Electivo 4', 'ELECTIVO'),
    ('IND031', 'Gestión del Medio Ambiente', 'OBLIGATORIO'),
    ('IND032', 'Curso Integrador 2 - Emprendimiento Industrial', 'OBLIGATORIO'),
    ('IND033', 'Electivo 5', 'ELECTIVO'),
    ('IND034', 'Taller de Investigación - Industrial', 'OBLIGATORIO'),
    ('IND035', 'Gestión de la Cadena de Abastecimiento', 'OBLIGATORIO');

-- Mallas (plan, curso, ciclo, créditos, horas semanales, sesiones, orden en la malla)
INSERT INTO plan_curso (id_plan, id_curso, ciclo, creditos, horas_semanales, cantidad_sesiones)
SELECT p.id_plan, c.id_curso, v.ciclo, v.creditos, v.horas, v.sesiones
FROM (VALUES
    ('ISI-2026', 'ISI001', 1, 4, 4, 2, 1),
    ('ISI-2026', 'ISI002', 1, 4, 4, 2, 2),
    ('ISI-2026', 'ISI003', 1, 4, 4, 2, 3),
    ('ISI-2026', 'ISI004', 1, 4, 4, 2, 4),
    ('ISI-2026', 'ISI005', 1, 4, 4, 2, 5),
    ('ISI-2026', 'ISI006', 1, 4, 4, 2, 6),
    ('ISI-2026', 'ISI007', 2, 4, 4, 2, 7),
    ('ISI-2026', 'ISI008', 2, 4, 4, 2, 8),
    ('ISI-2026', 'ISI009', 2, 4, 4, 2, 9),
    ('ISI-2026', 'ISI010', 2, 4, 4, 2, 10),
    ('ISI-2026', 'ISI011', 2, 4, 4, 2, 11),
    ('ISI-2026', 'ISI012', 2, 4, 4, 2, 12),
    ('ISI-2026', 'ISI013', 2, 4, 4, 2, 13),
    ('ISI-2026', 'ISI014', 3, 4, 4, 2, 14),
    ('ISI-2026', 'ISI015', 3, 4, 4, 2, 15),
    ('ISI-2026', 'ISI016', 3, 4, 4, 2, 16),
    ('ISI-2026', 'ISI017', 3, 4, 4, 2, 17),
    ('ISI-2026', 'ISI018', 3, 4, 4, 2, 18),
    ('ISI-2026', 'ISI019', 3, 4, 4, 2, 19),
    ('ISI-2026', 'ISI020', 3, 4, 4, 2, 20),
    ('ISI-2026', 'ISI021', 4, 4, 4, 2, 21),
    ('ISI-2026', 'ISI022', 4, 4, 4, 2, 22),
    ('ISI-2026', 'ISI023', 4, 4, 4, 2, 23),
    ('ISI-2026', 'ISI024', 4, 4, 4, 2, 24),
    ('ISI-2026', 'ISI025', 4, 4, 4, 2, 25),
    ('ISI-2026', 'ISI026', 4, 4, 4, 2, 26),
    ('ISI-2026', 'ISI027', 4, 4, 4, 2, 27),
    ('ISI-2026', 'ISI028', 4, 4, 4, 2, 28),
    ('ISI-2026', 'ISI029', 5, 4, 4, 2, 29),
    ('ISI-2026', 'ISI030', 5, 4, 4, 2, 30),
    ('ISI-2026', 'ISI031', 5, 4, 4, 2, 31),
    ('ISI-2026', 'ISI032', 5, 4, 4, 2, 32),
    ('ISI-2026', 'ISI033', 5, 4, 4, 2, 33),
    ('ISI-2026', 'ISI034', 5, 4, 4, 2, 34),
    ('ISI-2026', 'ISI035', 5, 4, 4, 2, 35),
    ('ISI-2026', 'ISI036', 6, 4, 4, 2, 36),
    ('ISI-2026', 'ISI037', 6, 4, 4, 2, 37),
    ('ISI-2026', 'ISI038', 6, 4, 4, 2, 38),
    ('ISI-2026', 'ISI039', 6, 4, 4, 2, 39),
    ('ISI-2026', 'ISI040', 6, 4, 4, 2, 40),
    ('ISI-2026', 'ISI041', 6, 4, 4, 2, 41),
    ('ISI-2026', 'ISI042', 6, 4, 4, 2, 42),
    ('ISI-2026', 'ISI043', 7, 4, 4, 2, 43),
    ('ISI-2026', 'ISI044', 7, 4, 4, 2, 44),
    ('ISI-2026', 'ISI045', 7, 4, 4, 2, 45),
    ('ISI-2026', 'ISI046', 7, 4, 4, 2, 46),
    ('ISI-2026', 'ISI047', 7, 4, 4, 2, 47),
    ('ISI-2026', 'ISI048', 7, 4, 4, 2, 48),
    ('ISI-2026', 'ISI049', 7, 4, 4, 2, 49),
    ('ISI-2026', 'ISI050', 8, 4, 4, 2, 50),
    ('ISI-2026', 'ISI051', 8, 4, 4, 2, 51),
    ('ISI-2026', 'ISI052', 8, 4, 4, 2, 52),
    ('ISI-2026', 'ISI053', 8, 4, 4, 2, 53),
    ('ISI-2026', 'ISI054', 8, 4, 4, 2, 54),
    ('ISI-2026', 'ISI055', 8, 4, 4, 2, 55),
    ('ISI-2026', 'ISI056', 8, 4, 4, 2, 56),
    ('ISI-2026', 'ISI057', 9, 4, 4, 2, 57),
    ('ISI-2026', 'ISI058', 9, 4, 4, 2, 58),
    ('ISI-2026', 'ISI059', 9, 4, 4, 2, 59),
    ('ISI-2026', 'ISI060', 9, 4, 4, 2, 60),
    ('ISI-2026', 'ISI061', 9, 4, 4, 2, 61),
    ('ISI-2026', 'ISI062', 9, 4, 4, 2, 62),
    ('ISI-2026', 'ISI063', 10, 4, 4, 2, 63),
    ('ISI-2026', 'ISI064', 10, 4, 4, 2, 64),
    ('ISI-2026', 'ISI065', 10, 4, 4, 2, 65),
    ('ISI-2026', 'ISI066', 10, 4, 4, 2, 66),
    ('ISI-2026', 'ISI067', 10, 4, 4, 2, 67),
    ('ISI-2026', 'ISI068', 10, 4, 4, 2, 68),
    ('ISI-2026', 'ISI069', 10, 4, 4, 2, 69),
    ('ELE-2026', 'ISI001', 1, 4, 4, 2, 1),
    ('ELE-2026', 'ISI002', 1, 4, 4, 2, 2),
    ('ELE-2026', 'ISI003', 1, 4, 4, 2, 3),
    ('ELE-2026', 'ISI004', 1, 4, 4, 2, 4),
    ('ELE-2026', 'ISI006', 1, 4, 4, 2, 5),
    ('ELE-2026', 'GEN001', 1, 4, 4, 2, 6),
    ('ELE-2026', 'GEN002', 1, 2, 2, 1, 7),
    ('ELE-2026', 'ISI033', 1, 4, 4, 2, 8),
    ('ELE-2026', 'ISI022', 2, 4, 4, 2, 9),
    ('ELE-2026', 'ISI008', 2, 4, 4, 2, 10),
    ('ELE-2026', 'ISI009', 2, 4, 4, 2, 11),
    ('ELE-2026', 'ISI005', 2, 4, 4, 2, 12),
    ('ELE-2026', 'ISI010', 2, 4, 4, 2, 13),
    ('ELE-2026', 'GEN003', 2, 4, 4, 2, 14),
    ('ELE-2026', 'ISI014', 3, 4, 4, 2, 15),
    ('ELE-2026', 'ISI015', 3, 4, 4, 2, 16),
    ('ELE-2026', 'ISI016', 3, 4, 4, 2, 17),
    ('ELE-2026', 'ISI019', 3, 4, 4, 2, 18),
    ('ELE-2026', 'ISI013', 3, 4, 4, 2, 19),
    ('ELE-2026', 'ELE001', 3, 4, 4, 2, 20),
    ('ELE-2026', 'ISI020', 3, 2, 2, 1, 21),
    ('ELE-2026', 'ISI021', 4, 4, 4, 2, 22),
    ('ELE-2026', 'ELE002', 4, 4, 4, 2, 23),
    ('ELE-2026', 'ISI018', 4, 4, 4, 2, 24),
    ('ELE-2026', 'ISI026', 4, 4, 4, 2, 25),
    ('ELE-2026', 'ISI027', 4, 4, 4, 2, 26),
    ('ELE-2026', 'ELE003', 4, 4, 4, 2, 27),
    ('ELE-2026', 'ISI028', 4, 2, 2, 1, 28),
    ('ELE-2026', 'ISI032', 4, 4, 4, 2, 29),
    ('ELE-2026', 'ELE004', 5, 4, 4, 2, 30),
    ('ELE-2026', 'GEN004', 5, 4, 4, 2, 31),
    ('ELE-2026', 'ELE005', 5, 4, 4, 2, 32),
    ('ELE-2026', 'ELE006', 5, 4, 4, 2, 33),
    ('ELE-2026', 'ELE007', 5, 4, 4, 2, 34),
    ('ELE-2026', 'GEN005', 5, 4, 4, 2, 35),
    ('ELE-2026', 'ELE008', 5, 4, 4, 2, 36),
    ('ELE-2026', 'ELE009', 6, 4, 4, 2, 37),
    ('ELE-2026', 'ELE010', 6, 4, 4, 2, 38),
    ('ELE-2026', 'ELE011', 6, 4, 4, 2, 39),
    ('ELE-2026', 'ELE012', 6, 4, 4, 2, 40),
    ('ELE-2026', 'ELE013', 6, 4, 4, 2, 41),
    ('ELE-2026', 'ELE014', 6, 4, 4, 2, 42),
    ('ELE-2026', 'ELE015', 7, 4, 4, 2, 43),
    ('ELE-2026', 'ELE016', 7, 4, 4, 2, 44),
    ('ELE-2026', 'ELE017', 7, 4, 4, 2, 45),
    ('ELE-2026', 'ISI069', 7, 4, 4, 2, 46),
    ('ELE-2026', 'ELE018', 7, 4, 4, 2, 47),
    ('ELE-2026', 'ELE019', 7, 4, 4, 2, 48),
    ('ELE-2026', 'ISI012', 7, 4, 4, 2, 49),
    ('ELE-2026', 'ELE020', 8, 4, 4, 2, 50),
    ('ELE-2026', 'ISI065', 8, 4, 4, 2, 51),
    ('ELE-2026', 'ELE021', 8, 4, 4, 2, 52),
    ('ELE-2026', 'ELE022', 8, 4, 4, 2, 53),
    ('ELE-2026', 'ELE023', 8, 4, 4, 2, 54),
    ('ELE-2026', 'ISI055', 8, 4, 4, 2, 55),
    ('ELE-2026', 'ELE024', 8, 4, 4, 2, 56),
    ('ELE-2026', 'ELE025', 9, 4, 4, 2, 57),
    ('ELE-2026', 'ISI066', 9, 4, 4, 2, 58),
    ('ELE-2026', 'ELE026', 9, 4, 4, 2, 59),
    ('ELE-2026', 'ELE027', 9, 4, 4, 2, 60),
    ('ELE-2026', 'ELE028', 9, 4, 4, 2, 61),
    ('ELE-2026', 'ELE029', 9, 4, 4, 2, 62),
    ('ELE-2026', 'ELE030', 9, 4, 4, 2, 63),
    ('ELE-2026', 'ELE031', 10, 4, 4, 2, 64),
    ('ELE-2026', 'ISI036', 10, 4, 4, 2, 65),
    ('ELE-2026', 'ELE032', 10, 4, 4, 2, 66),
    ('ELE-2026', 'ELE033', 10, 4, 4, 2, 67),
    ('ELE-2026', 'ELE034', 10, 4, 4, 2, 68),
    ('ELE-2026', 'ELE035', 10, 4, 4, 2, 69),
    ('CIV-2026', 'ISI001', 1, 4, 4, 2, 1),
    ('CIV-2026', 'ISI002', 1, 4, 4, 2, 2),
    ('CIV-2026', 'ISI003', 1, 4, 4, 2, 3),
    ('CIV-2026', 'ISI004', 1, 4, 4, 2, 4),
    ('CIV-2026', 'GEN002', 1, 2, 2, 1, 5),
    ('CIV-2026', 'ISI006', 1, 4, 4, 2, 6),
    ('CIV-2026', 'GEN001', 1, 4, 4, 2, 7),
    ('CIV-2026', 'ISI005', 2, 4, 4, 2, 8),
    ('CIV-2026', 'ISI016', 2, 4, 4, 2, 9),
    ('CIV-2026', 'ISI008', 2, 4, 4, 2, 10),
    ('CIV-2026', 'ISI009', 2, 4, 4, 2, 11),
    ('CIV-2026', 'ISI010', 2, 4, 4, 2, 12),
    ('CIV-2026', 'GEN003', 2, 4, 4, 2, 13),
    ('CIV-2026', 'ISI013', 2, 4, 4, 2, 14),
    ('CIV-2026', 'ISI014', 3, 4, 4, 2, 15),
    ('CIV-2026', 'ISI015', 3, 4, 4, 2, 16),
    ('CIV-2026', 'ISI012', 3, 4, 4, 2, 17),
    ('CIV-2026', 'ISI022', 3, 4, 4, 2, 18),
    ('CIV-2026', 'ISI019', 3, 4, 4, 2, 19),
    ('CIV-2026', 'CIV001', 3, 4, 4, 2, 20),
    ('CIV-2026', 'CIV002', 3, 4, 4, 2, 21),
    ('CIV-2026', 'ISI020', 3, 2, 2, 1, 22),
    ('CIV-2026', 'ISI021', 4, 4, 4, 2, 23),
    ('CIV-2026', 'ISI026', 4, 4, 4, 2, 24),
    ('CIV-2026', 'CIV003', 4, 4, 4, 2, 25),
    ('CIV-2026', 'CIV004', 4, 4, 4, 2, 26),
    ('CIV-2026', 'GEN006', 4, 4, 4, 2, 27),
    ('CIV-2026', 'CIV005', 4, 4, 4, 2, 28),
    ('CIV-2026', 'GEN007', 4, 2, 2, 1, 29),
    ('CIV-2026', 'CIV006', 4, 2, 2, 1, 30),
    ('CIV-2026', 'ISI033', 5, 4, 4, 2, 31),
    ('CIV-2026', 'GEN004', 5, 4, 4, 2, 32),
    ('CIV-2026', 'CIV007', 5, 4, 4, 2, 33),
    ('CIV-2026', 'CIV008', 5, 4, 4, 2, 34),
    ('CIV-2026', 'CIV009', 5, 4, 4, 2, 35),
    ('CIV-2026', 'CIV010', 5, 4, 4, 2, 36),
    ('CIV-2026', 'GEN005', 5, 4, 4, 2, 37),
    ('CIV-2026', 'CIV011', 6, 4, 4, 2, 38),
    ('CIV-2026', 'CIV012', 6, 4, 4, 2, 39),
    ('CIV-2026', 'ISI055', 6, 4, 4, 2, 40),
    ('CIV-2026', 'CIV013', 6, 4, 4, 2, 41),
    ('CIV-2026', 'CIV014', 6, 4, 4, 2, 42),
    ('CIV-2026', 'CIV015', 6, 4, 4, 2, 43),
    ('CIV-2026', 'CIV016', 6, 2, 2, 1, 44),
    ('CIV-2026', 'CIV017', 6, 2, 2, 1, 45),
    ('CIV-2026', 'ISI066', 7, 4, 4, 2, 46),
    ('CIV-2026', 'CIV018', 7, 4, 4, 2, 47),
    ('CIV-2026', 'CIV019', 7, 4, 4, 2, 48),
    ('CIV-2026', 'CIV020', 7, 4, 4, 2, 49),
    ('CIV-2026', 'CIV021', 7, 4, 4, 2, 50),
    ('CIV-2026', 'CIV022', 7, 4, 4, 2, 51),
    ('CIV-2026', 'CIV023', 7, 4, 4, 2, 52),
    ('CIV-2026', 'CIV024', 7, 2, 2, 1, 53),
    ('CIV-2026', 'CIV025', 8, 4, 4, 2, 54),
    ('CIV-2026', 'CIV026', 8, 4, 4, 2, 55),
    ('CIV-2026', 'CIV027', 8, 4, 4, 2, 56),
    ('CIV-2026', 'CIV028', 8, 4, 4, 2, 57),
    ('CIV-2026', 'CIV029', 8, 4, 4, 2, 58),
    ('CIV-2026', 'CIV030', 8, 4, 4, 2, 59),
    ('CIV-2026', 'CIV031', 8, 4, 4, 2, 60),
    ('CIV-2026', 'ISI065', 8, 4, 4, 2, 61),
    ('CIV-2026', 'CIV032', 9, 4, 4, 2, 62),
    ('CIV-2026', 'CIV033', 9, 4, 4, 2, 63),
    ('CIV-2026', 'CIV034', 9, 4, 4, 2, 64),
    ('CIV-2026', 'CIV035', 9, 4, 4, 2, 65),
    ('CIV-2026', 'CIV036', 9, 4, 4, 2, 66),
    ('CIV-2026', 'CIV037', 9, 4, 4, 2, 67),
    ('CIV-2026', 'CIV038', 9, 4, 4, 2, 68),
    ('CIV-2026', 'CIV039', 10, 4, 4, 2, 69),
    ('CIV-2026', 'CIV040', 10, 4, 4, 2, 70),
    ('CIV-2026', 'CIV041', 10, 4, 4, 2, 71),
    ('CIV-2026', 'CIV042', 10, 4, 4, 2, 72),
    ('CIV-2026', 'ISI069', 10, 4, 4, 2, 73),
    ('CIV-2026', 'GEN008', 10, 4, 4, 2, 74),
    ('CIV-2026', 'GEN009', 10, 4, 4, 2, 75),
    ('ECO-2026', 'ISI001', 1, 4, 4, 2, 1),
    ('ECO-2026', 'ISI012', 1, 4, 4, 2, 2),
    ('ECO-2026', 'ISI004', 1, 4, 4, 2, 3),
    ('ECO-2026', 'ECO001', 1, 4, 4, 2, 4),
    ('ECO-2026', 'GEN010', 1, 4, 4, 2, 5),
    ('ECO-2026', 'ISI003', 1, 4, 4, 2, 6),
    ('ECO-2026', 'ISI009', 2, 4, 4, 2, 7),
    ('ECO-2026', 'GEN011', 2, 4, 4, 2, 8),
    ('ECO-2026', 'ECO002', 2, 4, 4, 2, 9),
    ('ECO-2026', 'ECO003', 2, 4, 4, 2, 10),
    ('ECO-2026', 'ECO004', 2, 4, 4, 2, 11),
    ('ECO-2026', 'ISI008', 2, 4, 4, 2, 12),
    ('ECO-2026', 'ISI002', 3, 4, 4, 2, 13),
    ('ECO-2026', 'ECO005', 3, 4, 4, 2, 14),
    ('ECO-2026', 'GEN012', 3, 4, 4, 2, 15),
    ('ECO-2026', 'ECO006', 3, 4, 4, 2, 16),
    ('ECO-2026', 'GEN013', 3, 4, 4, 2, 17),
    ('ECO-2026', 'ISI015', 3, 4, 4, 2, 18),
    ('ECO-2026', 'ISI016', 4, 4, 4, 2, 19),
    ('ECO-2026', 'ECO007', 4, 4, 4, 2, 20),
    ('ECO-2026', 'ECO008', 4, 4, 4, 2, 21),
    ('ECO-2026', 'GEN014', 4, 4, 4, 2, 22),
    ('ECO-2026', 'ECO009', 4, 4, 4, 2, 23),
    ('ECO-2026', 'ISI021', 4, 4, 4, 2, 24),
    ('ECO-2026', 'ISI022', 5, 4, 4, 2, 25),
    ('ECO-2026', 'GEN015', 5, 4, 4, 2, 26),
    ('ECO-2026', 'ECO010', 5, 4, 4, 2, 27),
    ('ECO-2026', 'ECO011', 5, 4, 4, 2, 28),
    ('ECO-2026', 'ECO012', 5, 4, 4, 2, 29),
    ('ECO-2026', 'ECO013', 6, 4, 4, 2, 30),
    ('ECO-2026', 'ECO014', 6, 4, 4, 2, 31),
    ('ECO-2026', 'ECO015', 6, 4, 4, 2, 32),
    ('ECO-2026', 'ECO016', 6, 4, 4, 2, 33),
    ('ECO-2026', 'ECO017', 6, 4, 4, 2, 34),
    ('ECO-2026', 'ECO018', 6, 4, 4, 2, 35),
    ('ECO-2026', 'ECO019', 7, 4, 4, 2, 36),
    ('ECO-2026', 'ECO020', 7, 4, 4, 2, 37),
    ('ECO-2026', 'ECO021', 7, 4, 4, 2, 38),
    ('ECO-2026', 'ECO022', 7, 4, 4, 2, 39),
    ('ECO-2026', 'ECO023', 7, 4, 4, 2, 40),
    ('ECO-2026', 'ECO024', 7, 4, 4, 2, 41),
    ('ECO-2026', 'ISI066', 8, 4, 4, 2, 42),
    ('ECO-2026', 'ECO025', 8, 4, 4, 2, 43),
    ('ECO-2026', 'ECO026', 8, 4, 4, 2, 44),
    ('ECO-2026', 'ECO027', 8, 4, 4, 2, 45),
    ('ECO-2026', 'ECO028', 8, 4, 4, 2, 46),
    ('ECO-2026', 'ISI069', 8, 4, 4, 2, 47),
    ('ECO-2026', 'ECO029', 9, 4, 4, 2, 48),
    ('ECO-2026', 'ECO030', 9, 4, 4, 2, 49),
    ('ECO-2026', 'ECO031', 9, 4, 4, 2, 50),
    ('ECO-2026', 'ECO032', 9, 4, 4, 2, 51),
    ('ECO-2026', 'GEN008', 9, 4, 4, 2, 52),
    ('ECO-2026', 'ECO033', 9, 4, 4, 2, 53),
    ('ECO-2026', 'ECO034', 10, 4, 4, 2, 54),
    ('ECO-2026', 'ECO035', 10, 4, 4, 2, 55),
    ('ECO-2026', 'ECO036', 10, 4, 4, 2, 56),
    ('ECO-2026', 'ECO037', 10, 4, 4, 2, 57),
    ('ECO-2026', 'ECO038', 10, 4, 4, 2, 58),
    ('ECO-2026', 'GEN009', 10, 4, 4, 2, 59),
    ('CON-2026', 'ISI001', 1, 4, 4, 2, 1),
    ('CON-2026', 'ISI002', 1, 4, 4, 2, 2),
    ('CON-2026', 'ISI004', 1, 4, 4, 2, 3),
    ('CON-2026', 'GEN010', 1, 4, 4, 2, 4),
    ('CON-2026', 'CON001', 1, 4, 4, 2, 5),
    ('CON-2026', 'CON002', 1, 4, 4, 2, 6),
    ('CON-2026', 'ISI009', 2, 4, 4, 2, 7),
    ('CON-2026', 'ISI003', 2, 4, 4, 2, 8),
    ('CON-2026', 'GEN015', 2, 4, 4, 2, 9),
    ('CON-2026', 'CON003', 2, 4, 4, 2, 10),
    ('CON-2026', 'CON004', 2, 4, 4, 2, 11),
    ('CON-2026', 'GEN011', 2, 4, 4, 2, 12),
    ('CON-2026', 'ISI012', 3, 4, 4, 2, 13),
    ('CON-2026', 'ISI008', 3, 4, 4, 2, 14),
    ('CON-2026', 'CON005', 3, 4, 4, 2, 15),
    ('CON-2026', 'GEN014', 3, 4, 4, 2, 16),
    ('CON-2026', 'GEN012', 3, 4, 4, 2, 17),
    ('CON-2026', 'CON006', 3, 4, 4, 2, 18),
    ('CON-2026', 'ISI015', 4, 4, 4, 2, 19),
    ('CON-2026', 'ISI016', 4, 4, 4, 2, 20),
    ('CON-2026', 'CON007', 4, 4, 4, 2, 21),
    ('CON-2026', 'CON008', 4, 4, 4, 2, 22),
    ('CON-2026', 'CON009', 4, 4, 4, 2, 23),
    ('CON-2026', 'GEN013', 4, 4, 4, 2, 24),
    ('CON-2026', 'ISI021', 5, 4, 4, 2, 25),
    ('CON-2026', 'ISI022', 5, 4, 4, 2, 26),
    ('CON-2026', 'CON010', 5, 4, 4, 2, 27),
    ('CON-2026', 'CON011', 5, 4, 4, 2, 28),
    ('CON-2026', 'CON012', 5, 4, 4, 2, 29),
    ('CON-2026', 'CON013', 5, 4, 4, 2, 30),
    ('CON-2026', 'CON014', 6, 4, 4, 2, 31),
    ('CON-2026', 'CON015', 6, 4, 4, 2, 32),
    ('CON-2026', 'CON016', 6, 4, 4, 2, 33),
    ('CON-2026', 'CON017', 6, 4, 4, 2, 34),
    ('CON-2026', 'CON018', 6, 4, 4, 2, 35),
    ('CON-2026', 'ISI069', 6, 4, 4, 2, 36),
    ('CON-2026', 'CON019', 7, 4, 4, 2, 37),
    ('CON-2026', 'CON020', 7, 4, 4, 2, 38),
    ('CON-2026', 'CON021', 7, 4, 4, 2, 39),
    ('CON-2026', 'CON022', 7, 4, 4, 2, 40),
    ('CON-2026', 'CON023', 7, 4, 4, 2, 41),
    ('CON-2026', 'CON024', 7, 4, 4, 2, 42),
    ('CON-2026', 'CON025', 8, 4, 4, 2, 43),
    ('CON-2026', 'CON026', 8, 4, 4, 2, 44),
    ('CON-2026', 'CON027', 8, 4, 4, 2, 45),
    ('CON-2026', 'CON028', 8, 4, 4, 2, 46),
    ('CON-2026', 'CON029', 8, 4, 4, 2, 47),
    ('CON-2026', 'CON030', 8, 4, 4, 2, 48),
    ('CON-2026', 'ISI066', 9, 4, 4, 2, 49),
    ('CON-2026', 'CON031', 9, 4, 4, 2, 50),
    ('CON-2026', 'CON032', 9, 4, 4, 2, 51),
    ('CON-2026', 'CON033', 9, 4, 4, 2, 52),
    ('CON-2026', 'CON034', 9, 4, 4, 2, 53),
    ('CON-2026', 'CON035', 9, 4, 4, 2, 54),
    ('CON-2026', 'CON036', 10, 4, 4, 2, 55),
    ('CON-2026', 'CON037', 10, 4, 4, 2, 56),
    ('CON-2026', 'CON038', 10, 4, 4, 2, 57),
    ('CON-2026', 'CON039', 10, 4, 4, 2, 58),
    ('CON-2026', 'CON040', 10, 4, 4, 2, 59),
    ('CON-2026', 'CON041', 10, 4, 4, 2, 60),
    ('IND-2026', 'ISI001', 1, 4, 4, 2, 1),
    ('IND-2026', 'ISI003', 1, 4, 4, 2, 2),
    ('IND-2026', 'ISI004', 1, 4, 4, 2, 3),
    ('IND-2026', 'IND001', 1, 4, 4, 2, 4),
    ('IND-2026', 'ISI016', 1, 4, 4, 2, 5),
    ('IND-2026', 'ISI006', 1, 4, 4, 2, 6),
    ('IND-2026', 'ISI005', 2, 4, 4, 2, 7),
    ('IND-2026', 'ISI008', 2, 4, 4, 2, 8),
    ('IND-2026', 'ISI009', 2, 4, 4, 2, 9),
    ('IND-2026', 'GEN001', 2, 4, 4, 2, 10),
    ('IND-2026', 'ISI010', 2, 4, 4, 2, 11),
    ('IND-2026', 'GEN003', 2, 4, 4, 2, 12),
    ('IND-2026', 'ISI002', 2, 4, 4, 2, 13),
    ('IND-2026', 'GEN002', 2, 2, 2, 1, 14),
    ('IND-2026', 'ISI014', 3, 4, 4, 2, 15),
    ('IND-2026', 'ISI015', 3, 4, 4, 2, 16),
    ('IND-2026', 'ISI033', 3, 4, 4, 2, 17),
    ('IND-2026', 'ISI019', 3, 4, 4, 2, 18),
    ('IND-2026', 'IND002', 3, 4, 4, 2, 19),
    ('IND-2026', 'IND003', 3, 4, 4, 2, 20),
    ('IND-2026', 'ISI020', 3, 2, 2, 1, 21),
    ('IND-2026', 'ISI012', 3, 4, 4, 2, 22),
    ('IND-2026', 'ISI027', 4, 4, 4, 2, 23),
    ('IND-2026', 'ISI021', 4, 4, 4, 2, 24),
    ('IND-2026', 'IND004', 4, 4, 4, 2, 25),
    ('IND-2026', 'ISI022', 4, 4, 4, 2, 26),
    ('IND-2026', 'ISI026', 4, 4, 4, 2, 27),
    ('IND-2026', 'ISI013', 4, 4, 4, 2, 28),
    ('IND-2026', 'ISI028', 4, 2, 2, 1, 29),
    ('IND-2026', 'GEN007', 5, 2, 2, 1, 30),
    ('IND-2026', 'ISI042', 5, 4, 4, 2, 31),
    ('IND-2026', 'GEN006', 5, 4, 4, 2, 32),
    ('IND-2026', 'IND005', 5, 4, 4, 2, 33),
    ('IND-2026', 'IND006', 5, 4, 4, 2, 34),
    ('IND-2026', 'ISI018', 5, 4, 4, 2, 35),
    ('IND-2026', 'IND007', 5, 4, 4, 2, 36),
    ('IND-2026', 'GEN005', 5, 4, 4, 2, 37),
    ('IND-2026', 'IND008', 5, 2, 2, 1, 38),
    ('IND-2026', 'IND009', 6, 4, 4, 2, 39),
    ('IND-2026', 'IND010', 6, 4, 4, 2, 40),
    ('IND-2026', 'IND011', 6, 4, 4, 2, 41),
    ('IND-2026', 'IND012', 6, 4, 4, 2, 42),
    ('IND-2026', 'IND013', 6, 4, 4, 2, 43),
    ('IND-2026', 'IND014', 6, 4, 4, 2, 44),
    ('IND-2026', 'ISI069', 6, 4, 4, 2, 45),
    ('IND-2026', 'IND015', 7, 4, 4, 2, 46),
    ('IND-2026', 'ISI068', 7, 4, 4, 2, 47),
    ('IND-2026', 'IND016', 7, 4, 4, 2, 48),
    ('IND-2026', 'IND017', 7, 4, 4, 2, 49),
    ('IND-2026', 'IND018', 7, 4, 4, 2, 50),
    ('IND-2026', 'GEN008', 7, 4, 4, 2, 51),
    ('IND-2026', 'IND019', 7, 4, 4, 2, 52),
    ('IND-2026', 'IND020', 8, 4, 4, 2, 53),
    ('IND-2026', 'IND021', 8, 4, 4, 2, 54),
    ('IND-2026', 'IND022', 8, 4, 4, 2, 55),
    ('IND-2026', 'IND023', 8, 4, 4, 2, 56),
    ('IND-2026', 'IND024', 8, 4, 4, 2, 57),
    ('IND-2026', 'IND025', 8, 4, 4, 2, 58),
    ('IND-2026', 'GEN009', 8, 4, 4, 2, 59),
    ('IND-2026', 'IND026', 9, 4, 4, 2, 60),
    ('IND-2026', 'ISI066', 9, 4, 4, 2, 61),
    ('IND-2026', 'IND027', 9, 4, 4, 2, 62),
    ('IND-2026', 'IND028', 9, 4, 4, 2, 63),
    ('IND-2026', 'IND029', 9, 4, 4, 2, 64),
    ('IND-2026', 'ISI055', 9, 4, 4, 2, 65),
    ('IND-2026', 'IND030', 9, 4, 4, 2, 66),
    ('IND-2026', 'IND031', 10, 4, 4, 2, 67),
    ('IND-2026', 'IND032', 10, 4, 4, 2, 68),
    ('IND-2026', 'ISI065', 10, 4, 4, 2, 69),
    ('IND-2026', 'IND033', 10, 4, 4, 2, 70),
    ('IND-2026', 'ISI036', 10, 4, 4, 2, 71),
    ('IND-2026', 'IND034', 10, 4, 4, 2, 72),
    ('IND-2026', 'IND035', 10, 4, 4, 2, 73)
) AS v(plan, curso, ciclo, creditos, horas, sesiones, orden)
JOIN plan_estudio p ON p.codigo = v.plan
JOIN curso c ON c.codigo = v.curso
ORDER BY v.plan, v.orden;

-- Prerrequisitos (plan, curso, requisito)
INSERT INTO plan_curso_prerrequisito (id_plan_curso, id_plan_curso_requisito)
SELECT a.id_plan_curso, b.id_plan_curso
FROM (VALUES
    ('ISI-2026', 'ISI008', 'ISI003'),
    ('ISI-2026', 'ISI009', 'ISI004'),
    ('ISI-2026', 'ISI010', 'ISI006'),
    ('ISI-2026', 'ISI015', 'ISI008'),
    ('ISI-2026', 'ISI021', 'ISI015'),
    ('ISI-2026', 'ISI026', 'ISI014'),
    ('ELE-2026', 'ISI008', 'ISI003'),
    ('ELE-2026', 'ISI009', 'ISI004'),
    ('ELE-2026', 'ISI010', 'ISI006'),
    ('ELE-2026', 'ISI015', 'ISI008'),
    ('ELE-2026', 'ISI021', 'ISI015'),
    ('ELE-2026', 'ISI026', 'ISI014'),
    ('ELE-2026', 'ELE008', 'ISI032'),
    ('CIV-2026', 'ISI008', 'ISI003'),
    ('CIV-2026', 'ISI009', 'ISI004'),
    ('CIV-2026', 'ISI010', 'ISI006'),
    ('CIV-2026', 'ISI015', 'ISI008'),
    ('CIV-2026', 'ISI021', 'ISI015'),
    ('CIV-2026', 'ISI026', 'ISI014'),
    ('CIV-2026', 'CIV031', 'CIV023'),
    ('ECO-2026', 'ISI009', 'ISI004'),
    ('ECO-2026', 'GEN011', 'GEN010'),
    ('ECO-2026', 'ISI008', 'ISI003'),
    ('ECO-2026', 'ISI015', 'ISI008'),
    ('ECO-2026', 'ECO007', 'ECO005'),
    ('ECO-2026', 'ISI021', 'ISI015'),
    ('ECO-2026', 'ECO010', 'ECO008'),
    ('ECO-2026', 'ECO013', 'ECO011'),
    ('ECO-2026', 'ECO023', 'ECO017'),
    ('ECO-2026', 'ECO025', 'ECO019'),
    ('ECO-2026', 'ECO033', 'ECO027'),
    ('CON-2026', 'ISI009', 'ISI004'),
    ('CON-2026', 'GEN011', 'GEN010'),
    ('CON-2026', 'ISI008', 'ISI003'),
    ('CON-2026', 'ISI015', 'ISI008'),
    ('CON-2026', 'ISI021', 'ISI015'),
    ('CON-2026', 'CON032', 'CON028'),
    ('IND-2026', 'ISI008', 'ISI003'),
    ('IND-2026', 'ISI009', 'ISI004'),
    ('IND-2026', 'ISI010', 'ISI006'),
    ('IND-2026', 'ISI015', 'ISI008'),
    ('IND-2026', 'ISI021', 'ISI015'),
    ('IND-2026', 'ISI026', 'ISI014')
) AS v(plan, curso, requisito)
JOIN plan_estudio p ON p.codigo = v.plan
JOIN curso ca ON ca.codigo = v.curso
JOIN plan_curso a ON a.id_plan = p.id_plan AND a.id_curso = ca.id_curso
JOIN curso cb ON cb.codigo = v.requisito
JOIN plan_curso b ON b.id_plan = p.id_plan AND b.id_curso = cb.id_curso;

UPDATE plan_estudio SET estado = 'VIGENTE' WHERE estado = 'BORRADOR';


-- =========================================================
-- 2. DOCENTES, ESTUDIANTES Y USUARIOS
-- =========================================================

INSERT INTO docente (codigo, tipo_documento, numero_documento, nombres, apellidos, correo, telefono, activo)
VALUES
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

INSERT INTO docente (codigo, tipo_documento, numero_documento, nombres, apellidos, correo, telefono, activo)
SELECT v.codigo, 'DNI', v.dni, v.nombres, v.apellidos, v.correo, v.telefono, TRUE
FROM (VALUES
    ('DOC011', '90000011', 'Rosa Pilar', 'Tello Rojas', 'rosa.tello11@universidad.edu.pe', '900100011'),
    ('DOC012', '90000012', 'Víctor Mateo', 'Condori Zapata', 'victor.condori12@universidad.edu.pe', '900100012'),
    ('DOC013', '90000013', 'Ricardo Ignacio', 'Villanueva Medina', 'ricardo.villanueva13@universidad.edu.pe', '900100013'),
    ('DOC014', '90000014', 'Diana Elena', 'Sánchez Ramos', 'diana.sanchez14@universidad.edu.pe', '900100014'),
    ('DOC015', '90000015', 'Rodrigo Alberto', 'Gonzales Navarro', 'rodrigo.gonzales15@universidad.edu.pe', '900100015'),
    ('DOC016', '90000016', 'Diego Rafael', 'Gutiérrez Paredes', 'diego.gutierrez16@universidad.edu.pe', '900100016'),
    ('DOC017', '90000017', 'César Fernando', 'Aguilar León', 'cesar.aguilar17@universidad.edu.pe', '900100017'),
    ('DOC018', '90000018', 'Carlos Fernando', 'Mamani Palomino', 'carlos.mamani18@universidad.edu.pe', '900100018'),
    ('DOC019', '90000019', 'Bruno Ignacio', 'Torres Tello', 'bruno.torres19@universidad.edu.pe', '900100019'),
    ('DOC020', '90000020', 'Kevin Alejandro', 'Rodríguez Pinto', 'kevin.rodriguez20@universidad.edu.pe', '900100020'),
    ('DOC021', '90000021', 'Fiorella Luciana', 'Mamani Ccama', 'fiorella.mamani21@universidad.edu.pe', '900100021'),
    ('DOC022', '90000022', 'Fabricio Ignacio', 'Sánchez Ríos', 'fabricio.sanchez22@universidad.edu.pe', '900100022'),
    ('DOC023', '90000023', 'Eduardo Ignacio', 'Ccama Romero', 'eduardo.ccama23@universidad.edu.pe', '900100023'),
    ('DOC024', '90000024', 'Nicole Teresa', 'Morales Romero', 'nicole.morales24@universidad.edu.pe', '900100024'),
    ('DOC025', '90000025', 'Kevin Manuel', 'Díaz Quispe', 'kevin.diaz25@universidad.edu.pe', '900100025'),
    ('DOC026', '90000026', 'Martín Enrique', 'Pinto Arias', 'martin.pinto26@universidad.edu.pe', '900100026'),
    ('DOC027', '90000027', 'Camila Teresa', 'Chávez Sánchez', 'camila.chavez27@universidad.edu.pe', '900100027'),
    ('DOC028', '90000028', 'Rodrigo Ignacio', 'Pinto Cáceres', 'rodrigo.pinto28@universidad.edu.pe', '900100028'),
    ('DOC029', '90000029', 'Gabriela Esther', 'Palomino Tello', 'gabriela.palomino29@universidad.edu.pe', '900100029'),
    ('DOC030', '90000030', 'Alonso Rafael', 'Ríos Castillo', 'alonso.rios30@universidad.edu.pe', '900100030')
) AS v(codigo, dni, nombres, apellidos, correo, telefono);

INSERT INTO estudiante (codigo, tipo_documento, numero_documento, nombres, apellidos, fecha_nacimiento, correo, telefono, estado)
VALUES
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

INSERT INTO estudiante (codigo, tipo_documento, numero_documento, nombres, apellidos, fecha_nacimiento, correo, telefono, estado)
SELECT v.codigo, 'DNI', v.dni, v.nombres, v.apellidos, v.nacimiento::date, v.correo, v.telefono, 'ACTIVO'
FROM (VALUES
    ('EST011', '80000011', 'Sofía Isabel', 'Flores Torres', '2004-10-15', 'sofia.flores11@estudiante.edu.pe', '910200011'),
    ('EST012', '80000012', 'Brenda Teresa', 'Herrera Morales', '2005-07-18', 'brenda.herrera12@estudiante.edu.pe', '910200012'),
    ('EST013', '80000013', 'Antonella Elena', 'Medina Ortiz', '2004-09-09', 'antonella.medina13@estudiante.edu.pe', '910200013'),
    ('EST014', '80000014', 'Alonso Enrique', 'Tello Espinoza', '2005-06-04', 'alonso.tello14@estudiante.edu.pe', '910200014'),
    ('EST015', '80000015', 'Carlos Alberto', 'Medina Villanueva', '2004-02-20', 'carlos.medina15@estudiante.edu.pe', '910200015'),
    ('EST016', '80000016', 'Renzo Fernando', 'Torres García', '2005-11-19', 'renzo.torres16@estudiante.edu.pe', '910200016'),
    ('EST017', '80000017', 'Miguel Mateo', 'Chávez Silva', '2004-03-20', 'miguel.chavez17@estudiante.edu.pe', '910200017'),
    ('EST018', '80000018', 'César Antonio', 'Villanueva Cruz', '2004-07-13', 'cesar.villanueva18@estudiante.edu.pe', '910200018'),
    ('EST019', '80000019', 'Valeria Luciana', 'Huamán Quispe', '2005-11-12', 'valeria.huaman19@estudiante.edu.pe', '910200019'),
    ('EST020', '80000020', 'Carolina Esther', 'Medina Reyes', '2006-08-15', 'carolina.medina20@estudiante.edu.pe', '910200020'),
    ('EST021', '80000021', 'Joaquín Fernando', 'Herrera Benites', '2006-11-23', 'joaquin.herrera21@estudiante.edu.pe', '910200021'),
    ('EST022', '80000022', 'Luis Mateo', 'Quispe Medina', '2004-04-16', 'luis.quispe22@estudiante.edu.pe', '910200022'),
    ('EST023', '80000023', 'Christian Mateo', 'Díaz Vásquez', '2005-03-13', 'christian.diaz23@estudiante.edu.pe', '910200023'),
    ('EST024', '80000024', 'Andrea Cristina', 'Ramírez Gutiérrez', '2006-08-25', 'andrea.ramirez24@estudiante.edu.pe', '910200024'),
    ('EST025', '80000025', 'Rodrigo Enrique', 'Romero Espinoza', '2007-04-08', 'rodrigo.romero25@estudiante.edu.pe', '910200025'),
    ('EST026', '80000026', 'Karla Beatriz', 'Rodríguez Paredes', '2007-06-18', 'karla.rodriguez26@estudiante.edu.pe', '910200026'),
    ('EST027', '80000027', 'Renzo Mateo', 'Zapata Soto', '2007-10-10', 'renzo.zapata27@estudiante.edu.pe', '910200027'),
    ('EST028', '80000028', 'Juan Rafael', 'Vásquez Rojas', '2005-01-25', 'juan.vasquez28@estudiante.edu.pe', '910200028'),
    ('EST029', '80000029', 'Alessandra Esther', 'Villanueva Huamán', '2006-06-06', 'alessandra.villanueva29@estudiante.edu.pe', '910200029'),
    ('EST030', '80000030', 'Eduardo Alejandro', 'Condori García', '2007-02-08', 'eduardo.condori30@estudiante.edu.pe', '910200030'),
    ('EST031', '80000031', 'César Fernando', 'Reyes Herrera', '2005-11-21', 'cesar.reyes31@estudiante.edu.pe', '910200031'),
    ('EST032', '80000032', 'Jhon Ignacio', 'Ríos Gonzales', '2007-11-12', 'jhon.rios32@estudiante.edu.pe', '910200032'),
    ('EST033', '80000033', 'Lizbeth Cristina', 'Quispe León', '2005-07-01', 'lizbeth.quispe33@estudiante.edu.pe', '910200033'),
    ('EST034', '80000034', 'César Enrique', 'Cruz Condori', '2006-10-01', 'cesar.cruz34@estudiante.edu.pe', '910200034'),
    ('EST035', '80000035', 'Juan Antonio', 'Arias Sánchez', '2006-01-05', 'juan.arias35@estudiante.edu.pe', '910200035'),
    ('EST036', '80000036', 'Nicole Beatriz', 'Paredes Condori', '2005-07-08', 'nicole.paredes36@estudiante.edu.pe', '910200036'),
    ('EST037', '80000037', 'María Pilar', 'Gonzales Palomino', '2005-05-26', 'maria.gonzales37@estudiante.edu.pe', '910200037'),
    ('EST038', '80000038', 'Sofía Cristina', 'Díaz Cabrera', '2004-02-27', 'sofia.diaz38@estudiante.edu.pe', '910200038'),
    ('EST039', '80000039', 'Óscar Alejandro', 'Salazar Cabrera', '2004-12-11', 'oscar.salazar39@estudiante.edu.pe', '910200039'),
    ('EST040', '80000040', 'Ana Victoria', 'Gonzales Morales', '2006-12-28', 'ana.gonzales40@estudiante.edu.pe', '910200040'),
    ('EST041', '80000041', 'Lizbeth Esther', 'Salazar Castillo', '2005-06-15', 'lizbeth.salazar41@estudiante.edu.pe', '910200041'),
    ('EST042', '80000042', 'Kevin Alejandro', 'Castillo Vásquez', '2004-07-05', 'kevin.castillo42@estudiante.edu.pe', '910200042'),
    ('EST043', '80000043', 'Martín Rafael', 'Flores Cabrera', '2006-02-10', 'martin.flores43@estudiante.edu.pe', '910200043'),
    ('EST044', '80000044', 'Víctor Alberto', 'Cáceres Mendoza', '2004-10-10', 'victor.caceres44@estudiante.edu.pe', '910200044'),
    ('EST045', '80000045', 'Martín Antonio', 'Morales Rojas', '2006-03-24', 'martin.morales45@estudiante.edu.pe', '910200045'),
    ('EST046', '80000046', 'Samuel Manuel', 'Vásquez Ramos', '2005-09-10', 'samuel.vasquez46@estudiante.edu.pe', '910200046'),
    ('EST047', '80000047', 'José Ignacio', 'Ríos Paredes', '2005-03-24', 'jose.rios47@estudiante.edu.pe', '910200047'),
    ('EST048', '80000048', 'Valeria Pilar', 'Valdivia Pinto', '2005-01-27', 'valeria.valdivia48@estudiante.edu.pe', '910200048'),
    ('EST049', '80000049', 'Diana Victoria', 'Díaz Rojas', '2006-08-04', 'diana.diaz49@estudiante.edu.pe', '910200049'),
    ('EST050', '80000050', 'Alex Enrique', 'Paredes Silva', '2006-02-18', 'alex.paredes50@estudiante.edu.pe', '910200050'),
    ('EST051', '80000051', 'Paola Cristina', 'Mamani Huamán', '2007-08-25', 'paola.mamani51@estudiante.edu.pe', '910200051'),
    ('EST052', '80000052', 'Rosa Pilar', 'Salazar Reyes', '2005-11-28', 'rosa.salazar52@estudiante.edu.pe', '910200052'),
    ('EST053', '80000053', 'Patricia Cristina', 'Paredes Condori', '2005-07-07', 'patricia.paredes53@estudiante.edu.pe', '910200053'),
    ('EST054', '80000054', 'Sofía Cristina', 'Sánchez Reyes', '2006-08-09', 'sofia.sanchez54@estudiante.edu.pe', '910200054'),
    ('EST055', '80000055', 'Fabricio Enrique', 'Espinoza Ramos', '2005-08-21', 'fabricio.espinoza55@estudiante.edu.pe', '910200055'),
    ('EST056', '80000056', 'Gonzalo Enrique', 'Gonzales Navarro', '2005-11-27', 'gonzalo.gonzales56@estudiante.edu.pe', '910200056'),
    ('EST057', '80000057', 'Alessandra Isabel', 'Ccama Soto', '2007-01-09', 'alessandra.ccama57@estudiante.edu.pe', '910200057'),
    ('EST058', '80000058', 'Joaquín Ignacio', 'Silva Salazar', '2007-01-25', 'joaquin.silva58@estudiante.edu.pe', '910200058'),
    ('EST059', '80000059', 'María Victoria', 'Herrera Morales', '2005-10-21', 'maria.herrera59@estudiante.edu.pe', '910200059'),
    ('EST060', '80000060', 'Juan Antonio', 'Salazar Chávez', '2005-04-20', 'juan.salazar60@estudiante.edu.pe', '910200060'),
    ('EST061', '80000061', 'Rosa Pilar', 'Díaz Rojas', '2006-05-14', 'rosa.diaz61@estudiante.edu.pe', '910200061'),
    ('EST062', '80000062', 'Milagros Cristina', 'Salazar Paredes', '2005-10-16', 'milagros.salazar62@estudiante.edu.pe', '910200062'),
    ('EST063', '80000063', 'Milagros Beatriz', 'Rodríguez Silva', '2005-05-27', 'milagros.rodriguez63@estudiante.edu.pe', '910200063'),
    ('EST064', '80000064', 'Franco Alejandro', 'Mendoza Villanueva', '2006-07-28', 'franco.mendoza64@estudiante.edu.pe', '910200064'),
    ('EST065', '80000065', 'Eduardo Alejandro', 'Silva Arias', '2006-09-17', 'eduardo.silva65@estudiante.edu.pe', '910200065'),
    ('EST066', '80000066', 'Lucía Pilar', 'Ramírez Gutiérrez', '2004-09-28', 'lucia.ramirez66@estudiante.edu.pe', '910200066'),
    ('EST067', '80000067', 'Fiorella Victoria', 'Mendoza Ríos', '2004-09-05', 'fiorella.mendoza67@estudiante.edu.pe', '910200067'),
    ('EST068', '80000068', 'Alonso Antonio', 'Palomino Gonzales', '2005-06-21', 'alonso.palomino68@estudiante.edu.pe', '910200068'),
    ('EST069', '80000069', 'Karla Beatriz', 'Soto Torres', '2006-11-19', 'karla.soto69@estudiante.edu.pe', '910200069'),
    ('EST070', '80000070', 'Óscar Antonio', 'Díaz Espinoza', '2004-12-12', 'oscar.diaz70@estudiante.edu.pe', '910200070'),
    ('EST071', '80000071', 'Samuel Antonio', 'Condori Tello', '2005-08-18', 'samuel.condori71@estudiante.edu.pe', '910200071'),
    ('EST072', '80000072', 'Carlos Ignacio', 'Gonzales León', '2006-03-11', 'carlos.gonzales72@estudiante.edu.pe', '910200072'),
    ('EST073', '80000073', 'Mariana Esther', 'Salazar Rodríguez', '2007-09-07', 'mariana.salazar73@estudiante.edu.pe', '910200073'),
    ('EST074', '80000074', 'Lizbeth Beatriz', 'Vargas Chávez', '2005-08-07', 'lizbeth.vargas74@estudiante.edu.pe', '910200074'),
    ('EST075', '80000075', 'Rodrigo Fernando', 'Pinto Mendoza', '2006-11-24', 'rodrigo.pinto75@estudiante.edu.pe', '910200075'),
    ('EST076', '80000076', 'Fernanda Victoria', 'Sánchez Mamani', '2006-12-22', 'fernanda.sanchez76@estudiante.edu.pe', '910200076'),
    ('EST077', '80000077', 'Diego Rafael', 'Rodríguez Palomino', '2007-11-21', 'diego.rodriguez77@estudiante.edu.pe', '910200077'),
    ('EST078', '80000078', 'Rosa Teresa', 'Espinoza Paredes', '2006-03-04', 'rosa.espinoza78@estudiante.edu.pe', '910200078'),
    ('EST079', '80000079', 'Diana Isabel', 'Ortiz Valdivia', '2005-06-25', 'diana.ortiz79@estudiante.edu.pe', '910200079'),
    ('EST080', '80000080', 'Lizbeth Pilar', 'Romero Rojas', '2006-05-02', 'lizbeth.romero80@estudiante.edu.pe', '910200080'),
    ('EST081', '80000081', 'Valeria Luciana', 'Tello Zapata', '2006-10-16', 'valeria.tello81@estudiante.edu.pe', '910200081'),
    ('EST082', '80000082', 'Gabriela Elena', 'Vásquez Cáceres', '2006-01-02', 'gabriela.vasquez82@estudiante.edu.pe', '910200082'),
    ('EST083', '80000083', 'Patricia Cristina', 'Pinto Torres', '2005-08-08', 'patricia.pinto83@estudiante.edu.pe', '910200083'),
    ('EST084', '80000084', 'Rosa Cristina', 'Condori Flores', '2005-04-20', 'rosa.condori84@estudiante.edu.pe', '910200084'),
    ('EST085', '80000085', 'Gabriela Teresa', 'Romero Rodríguez', '2005-04-13', 'gabriela.romero85@estudiante.edu.pe', '910200085'),
    ('EST086', '80000086', 'Patricia Pilar', 'Reyes Espinoza', '2005-12-19', 'patricia.reyes86@estudiante.edu.pe', '910200086'),
    ('EST087', '80000087', 'Juan Fernando', 'Mendoza Villanueva', '2006-09-06', 'juan.mendoza87@estudiante.edu.pe', '910200087'),
    ('EST088', '80000088', 'Joaquín Rafael', 'García Vargas', '2006-01-09', 'joaquin.garcia88@estudiante.edu.pe', '910200088'),
    ('EST089', '80000089', 'Sofía Beatriz', 'Flores Mendoza', '2004-11-26', 'sofia.flores89@estudiante.edu.pe', '910200089'),
    ('EST090', '80000090', 'Piero Ignacio', 'Morales Cabrera', '2006-04-21', 'piero.morales90@estudiante.edu.pe', '910200090'),
    ('EST091', '80000091', 'Lucía Esther', 'Mendoza García', '2005-10-21', 'lucia.mendoza91@estudiante.edu.pe', '910200091'),
    ('EST092', '80000092', 'Fabricio Antonio', 'Palomino Cabrera', '2004-10-18', 'fabricio.palomino92@estudiante.edu.pe', '910200092'),
    ('EST093', '80000093', 'Gabriela Teresa', 'Mamani Vargas', '2006-01-14', 'gabriela.mamani93@estudiante.edu.pe', '910200093'),
    ('EST094', '80000094', 'Daniela Beatriz', 'Palomino Castillo', '2004-06-13', 'daniela.palomino94@estudiante.edu.pe', '910200094'),
    ('EST095', '80000095', 'Mariana Elena', 'León Díaz', '2005-09-25', 'mariana.leon95@estudiante.edu.pe', '910200095'),
    ('EST096', '80000096', 'Antonella Cristina', 'Ramírez Navarro', '2005-02-05', 'antonella.ramirez96@estudiante.edu.pe', '910200096'),
    ('EST097', '80000097', 'Nicole Cristina', 'Morales Paredes', '2007-12-22', 'nicole.morales97@estudiante.edu.pe', '910200097'),
    ('EST098', '80000098', 'Daniela Esther', 'Benites Gonzales', '2005-11-19', 'daniela.benites98@estudiante.edu.pe', '910200098'),
    ('EST099', '80000099', 'Melissa Beatriz', 'Pinto Herrera', '2005-02-08', 'melissa.pinto99@estudiante.edu.pe', '910200099'),
    ('EST100', '80000100', 'César Ignacio', 'Sánchez Huamán', '2007-01-20', 'cesar.sanchez100@estudiante.edu.pe', '910200100'),
    ('EST101', '80000101', 'Diana Esther', 'Torres Aguilar', '2005-11-01', 'diana.torres101@estudiante.edu.pe', '910200101'),
    ('EST102', '80000102', 'Antonella Elena', 'Aguilar Espinoza', '2006-08-24', 'antonella.aguilar102@estudiante.edu.pe', '910200102'),
    ('EST103', '80000103', 'Alonso Alejandro', 'Reyes Vásquez', '2007-10-18', 'alonso.reyes103@estudiante.edu.pe', '910200103'),
    ('EST104', '80000104', 'Eduardo Rafael', 'Chávez Ortiz', '2005-06-06', 'eduardo.chavez104@estudiante.edu.pe', '910200104'),
    ('EST105', '80000105', 'Karla Luciana', 'Mendoza Arias', '2005-05-18', 'karla.mendoza105@estudiante.edu.pe', '910200105'),
    ('EST106', '80000106', 'Rodrigo Manuel', 'Ramírez Morales', '2006-01-24', 'rodrigo.ramirez106@estudiante.edu.pe', '910200106'),
    ('EST107', '80000107', 'Paola Beatriz', 'Medina Aguilar', '2004-08-22', 'paola.medina107@estudiante.edu.pe', '910200107'),
    ('EST108', '80000108', 'Gonzalo Mateo', 'Cruz Condori', '2006-12-21', 'gonzalo.cruz108@estudiante.edu.pe', '910200108'),
    ('EST109', '80000109', 'Christian Mateo', 'Paredes Aguilar', '2004-04-01', 'christian.paredes109@estudiante.edu.pe', '910200109'),
    ('EST110', '80000110', 'Marco Manuel', 'Palomino Villanueva', '2005-06-28', 'marco.palomino110@estudiante.edu.pe', '910200110'),
    ('EST111', '80000111', 'Milagros Luciana', 'Silva Vásquez', '2005-09-07', 'milagros.silva111@estudiante.edu.pe', '910200111'),
    ('EST112', '80000112', 'Gabriela Elena', 'Herrera Benites', '2005-11-17', 'gabriela.herrera112@estudiante.edu.pe', '910200112'),
    ('EST113', '80000113', 'María Elena', 'Huamán Salazar', '2004-03-15', 'maria.huaman113@estudiante.edu.pe', '910200113'),
    ('EST114', '80000114', 'Marco Mateo', 'Navarro Salazar', '2004-03-04', 'marco.navarro114@estudiante.edu.pe', '910200114'),
    ('EST115', '80000115', 'César Enrique', 'Palomino Ríos', '2006-02-01', 'cesar.palomino115@estudiante.edu.pe', '910200115'),
    ('EST116', '80000116', 'Ana Teresa', 'Silva Paredes', '2004-02-02', 'ana.silva116@estudiante.edu.pe', '910200116'),
    ('EST117', '80000117', 'Martín Manuel', 'Ríos Rojas', '2005-03-01', 'martin.rios117@estudiante.edu.pe', '910200117'),
    ('EST118', '80000118', 'Antonella Luciana', 'Rojas Ortiz', '2006-06-25', 'antonella.rojas118@estudiante.edu.pe', '910200118'),
    ('EST119', '80000119', 'Renzo Fernando', 'Ríos Arias', '2005-05-08', 'renzo.rios119@estudiante.edu.pe', '910200119'),
    ('EST120', '80000120', 'Ana Pilar', 'Arias Gutiérrez', '2005-08-10', 'ana.arias120@estudiante.edu.pe', '910200120'),
    ('EST121', '80000121', 'Eduardo Ignacio', 'Vásquez Paredes', '2005-05-09', 'eduardo.vasquez121@estudiante.edu.pe', '910200121'),
    ('EST122', '80000122', 'Jhon Fernando', 'Ortiz Reyes', '2005-11-04', 'jhon.ortiz122@estudiante.edu.pe', '910200122'),
    ('EST123', '80000123', 'Gabriela Elena', 'Córdova Ríos', '2005-08-19', 'gabriela.cordova123@estudiante.edu.pe', '910200123'),
    ('EST124', '80000124', 'Melissa Cristina', 'Gutiérrez Silva', '2007-06-14', 'melissa.gutierrez124@estudiante.edu.pe', '910200124'),
    ('EST125', '80000125', 'Karla Isabel', 'Sánchez Salazar', '2006-05-13', 'karla.sanchez125@estudiante.edu.pe', '910200125'),
    ('EST126', '80000126', 'Fernanda Isabel', 'Huamán Chávez', '2007-01-23', 'fernanda.huaman126@estudiante.edu.pe', '910200126'),
    ('EST127', '80000127', 'Carolina Pilar', 'Romero Cabrera', '2005-01-10', 'carolina.romero127@estudiante.edu.pe', '910200127'),
    ('EST128', '80000128', 'Carlos Enrique', 'Huamán Villanueva', '2005-12-13', 'carlos.huaman128@estudiante.edu.pe', '910200128'),
    ('EST129', '80000129', 'Eduardo Alejandro', 'Condori Córdova', '2005-11-27', 'eduardo.condori129@estudiante.edu.pe', '910200129'),
    ('EST130', '80000130', 'Sofía Pilar', 'Vásquez Benites', '2006-12-02', 'sofia.vasquez130@estudiante.edu.pe', '910200130'),
    ('EST131', '80000131', 'Claudia Beatriz', 'García Ramos', '2006-03-14', 'claudia.garcia131@estudiante.edu.pe', '910200131'),
    ('EST132', '80000132', 'Diego Fernando', 'Vásquez Ortiz', '2005-01-04', 'diego.vasquez132@estudiante.edu.pe', '910200132'),
    ('EST133', '80000133', 'Marco Alberto', 'Córdova Zapata', '2004-02-09', 'marco.cordova133@estudiante.edu.pe', '910200133'),
    ('EST134', '80000134', 'Karla Elena', 'Cáceres Huamán', '2004-04-15', 'karla.caceres134@estudiante.edu.pe', '910200134'),
    ('EST135', '80000135', 'Fernanda Pilar', 'Gutiérrez Gonzales', '2006-07-09', 'fernanda.gutierrez135@estudiante.edu.pe', '910200135'),
    ('EST136', '80000136', 'Piero Ignacio', 'Huamán Cabrera', '2004-03-20', 'piero.huaman136@estudiante.edu.pe', '910200136'),
    ('EST137', '80000137', 'Karla Cristina', 'Chávez Soto', '2005-08-21', 'karla.chavez137@estudiante.edu.pe', '910200137'),
    ('EST138', '80000138', 'Antonella Elena', 'Mendoza Cruz', '2006-05-22', 'antonella.mendoza138@estudiante.edu.pe', '910200138'),
    ('EST139', '80000139', 'Brenda Isabel', 'Huamán Ramos', '2005-02-07', 'brenda.huaman139@estudiante.edu.pe', '910200139'),
    ('EST140', '80000140', 'Diego Alberto', 'Cabrera Reyes', '2006-05-16', 'diego.cabrera140@estudiante.edu.pe', '910200140'),
    ('EST141', '80000141', 'Jhon Manuel', 'Flores Paredes', '2004-10-23', 'jhon.flores141@estudiante.edu.pe', '910200141'),
    ('EST142', '80000142', 'Claudia Cristina', 'Córdova Castillo', '2004-05-18', 'claudia.cordova142@estudiante.edu.pe', '910200142'),
    ('EST143', '80000143', 'Carlos Alberto', 'Ríos Herrera', '2005-01-21', 'carlos.rios143@estudiante.edu.pe', '910200143'),
    ('EST144', '80000144', 'Valeria Cristina', 'Sánchez Gutiérrez', '2007-04-14', 'valeria.sanchez144@estudiante.edu.pe', '910200144'),
    ('EST145', '80000145', 'Carolina Isabel', 'Sánchez Flores', '2005-09-16', 'carolina.sanchez145@estudiante.edu.pe', '910200145'),
    ('EST146', '80000146', 'Óscar Manuel', 'Ortiz Benites', '2006-03-10', 'oscar.ortiz146@estudiante.edu.pe', '910200146'),
    ('EST147', '80000147', 'Diego Enrique', 'Ccama Aguilar', '2006-04-20', 'diego.ccama147@estudiante.edu.pe', '910200147'),
    ('EST148', '80000148', 'Renzo Fernando', 'Pinto Vargas', '2005-12-28', 'renzo.pinto148@estudiante.edu.pe', '910200148'),
    ('EST149', '80000149', 'Jorge Enrique', 'Herrera Ramírez', '2007-12-25', 'jorge.herrera149@estudiante.edu.pe', '910200149'),
    ('EST150', '80000150', 'Luis Alejandro', 'Soto Ramos', '2005-02-21', 'luis.soto150@estudiante.edu.pe', '910200150'),
    ('EST151', '80000151', 'Antonella Elena', 'Aguilar Romero', '2005-07-24', 'antonella.aguilar151@estudiante.edu.pe', '910200151'),
    ('EST152', '80000152', 'Brenda Isabel', 'Romero Díaz', '2007-06-26', 'brenda.romero152@estudiante.edu.pe', '910200152'),
    ('EST153', '80000153', 'Renzo Alberto', 'Gonzales Ramos', '2007-10-09', 'renzo.gonzales153@estudiante.edu.pe', '910200153'),
    ('EST154', '80000154', 'Ricardo Enrique', 'Palomino Díaz', '2006-05-13', 'ricardo.palomino154@estudiante.edu.pe', '910200154')
) AS v(codigo, dni, nombres, apellidos, nacimiento, correo, telefono);

-- Usuarios (contraseña de todos: 123456)
INSERT INTO usuario (id_docente, nombre_usuario, nombre_mostrar, password_hash)
SELECT id_docente, 'cmendoza', 'Carlos Mendoza', '$2a$10$f8iGTVyfr3h8Kg3BR6WBFuM5/OjvPEQ7W8Qeme3/gBbRlm3jCahze'
FROM docente WHERE codigo = 'DOC001';

INSERT INTO usuario (id_docente, nombre_usuario, nombre_mostrar, password_hash, activo)
SELECT id_docente, 'jperez', 'Juan Pérez', '$2a$10$f8iGTVyfr3h8Kg3BR6WBFuM5/OjvPEQ7W8Qeme3/gBbRlm3jCahze', FALSE
FROM docente WHERE codigo = 'DOC004';

INSERT INTO usuario (id_docente, nombre_usuario, nombre_mostrar, password_hash)
SELECT d.id_docente, v.usuario, v.nombre, '$2a$10$f8iGTVyfr3h8Kg3BR6WBFuM5/OjvPEQ7W8Qeme3/gBbRlm3jCahze'
FROM (VALUES
    ('DOC002', 'mflores', 'Maria Flores'),
    ('DOC003', 'jmendoza', 'Jorge Mendoza'),
    ('DOC005', 'lhuaman', 'Luis Huaman'),
    ('DOC006', 'rgutierrez', 'Rosa Gutierrez'),
    ('DOC007', 'mchavez', 'Miguel Chavez'),
    ('DOC008', 'cvargas', 'Carmen Vargas'),
    ('DOC009', 'dponce', 'David Ponce'),
    ('DOC010', 'squispe', 'Silvia Quispe'),
    ('DOC011', 'rtello', 'Rosa Tello'),
    ('DOC012', 'vcondori', 'Víctor Condori'),
    ('DOC013', 'rvillanueva', 'Ricardo Villanueva'),
    ('DOC014', 'dsanchez', 'Diana Sánchez'),
    ('DOC015', 'rgonzales', 'Rodrigo Gonzales'),
    ('DOC016', 'dgutierrez', 'Diego Gutiérrez'),
    ('DOC017', 'caguilar', 'César Aguilar'),
    ('DOC018', 'cmamani', 'Carlos Mamani'),
    ('DOC019', 'btorres', 'Bruno Torres'),
    ('DOC020', 'krodriguez', 'Kevin Rodríguez'),
    ('DOC021', 'fmamani', 'Fiorella Mamani'),
    ('DOC022', 'fsanchez', 'Fabricio Sánchez'),
    ('DOC023', 'eccama', 'Eduardo Ccama'),
    ('DOC024', 'nmorales', 'Nicole Morales'),
    ('DOC025', 'kdiaz', 'Kevin Díaz'),
    ('DOC026', 'mpinto', 'Martín Pinto'),
    ('DOC027', 'cchavez', 'Camila Chávez'),
    ('DOC028', 'rpinto', 'Rodrigo Pinto'),
    ('DOC029', 'gpalomino', 'Gabriela Palomino'),
    ('DOC030', 'arios', 'Alonso Ríos')
) AS v(docente, usuario, nombre)
JOIN docente d ON d.codigo = v.docente;

INSERT INTO usuario_rol (id_usuario, id_rol)
SELECT u.id_usuario, r.id_rol
FROM usuario u
JOIN rol r ON r.codigo = 'ADMINISTRADOR'
WHERE u.nombre_usuario = 'cmendoza';

INSERT INTO usuario_rol (id_usuario, id_rol)
SELECT u.id_usuario, r.id_rol
FROM usuario u
JOIN rol r ON r.codigo = 'DOCENTE'
WHERE u.id_docente IS NOT NULL;


-- =========================================================
-- 3. PERIODOS Y PLANES DE LOS ESTUDIANTES
-- =========================================================

-- Todos se crean PLANIFICADO para cargar esquemas y secciones; luego se cierran o inician
INSERT INTO periodo_academico (codigo, fecha_inicio, fecha_fin, inicio_matricula, fin_matricula)
VALUES
    ('2025-1', '2025-03-17', '2025-07-18', '2025-02-17', '2025-03-14'),
    ('2025-2', '2025-08-18', '2025-12-19', '2025-07-21', '2025-08-15'),
    ('2026-1', '2026-03-16', '2026-07-17', '2026-02-16', '2026-03-13'),
    ('2026-2', '2026-08-15', '2026-12-20', '2026-07-15', '2026-08-14'),
    ('2027-1', '2027-03-15', '2027-07-16', '2026-11-16', '2027-03-12');

INSERT INTO estudiante_plan (id_estudiante, id_plan, fecha_ingreso)
SELECT e.id_estudiante, p.id_plan, v.ingreso::date
FROM (VALUES
    ('EST001', '2026-08-01'),
    ('EST002', '2026-08-01'),
    ('EST003', '2026-11-28'),
    ('EST004', '2026-11-28'),
    ('EST005', '2026-11-28')
) AS v(estudiante, ingreso)
JOIN estudiante e ON e.codigo = v.estudiante
JOIN plan_estudio p ON p.codigo = 'ISI-2026';

-- Promociones nuevas: (estudiante, plan, promoción 1–4, fecha de ingreso, habilidad, asistencia esperada)
CREATE TEMP TABLE carga_cohorte (codigo VARCHAR, plan VARCHAR, ingreso INT, fecha DATE, habilidad NUMERIC, asistencia NUMERIC);

INSERT INTO carga_cohorte
VALUES
    ('EST011', 'ISI-2026', 1, '2025-03-10', 18.7, 0.97),
    ('EST012', 'ISI-2026', 1, '2025-03-10', 15.6, 0.96),
    ('EST013', 'ISI-2026', 1, '2025-03-10', 18.9, 1.0),
    ('EST014', 'ISI-2026', 1, '2025-03-10', 15.2, 0.88),
    ('EST015', 'ISI-2026', 1, '2025-03-10', 16.4, 0.98),
    ('EST016', 'ISI-2026', 1, '2025-03-10', 18.7, 0.99),
    ('EST017', 'ISI-2026', 2, '2025-08-11', 17.3, 0.95),
    ('EST018', 'ISI-2026', 2, '2025-08-11', 17.3, 0.96),
    ('EST019', 'ISI-2026', 2, '2025-08-11', 18.8, 0.95),
    ('EST020', 'ISI-2026', 2, '2025-08-11', 18.3, 0.96),
    ('EST021', 'ISI-2026', 2, '2025-08-11', 11.2, 0.71),
    ('EST022', 'ISI-2026', 2, '2025-08-11', 18.6, 0.96),
    ('EST023', 'ISI-2026', 3, '2026-03-09', 14.6, 0.94),
    ('EST024', 'ISI-2026', 3, '2026-03-09', 16.5, 0.96),
    ('EST025', 'ISI-2026', 3, '2026-03-09', 10.3, 0.74),
    ('EST026', 'ISI-2026', 3, '2026-03-09', 18.3, 0.96),
    ('EST027', 'ISI-2026', 3, '2026-03-09', 17.8, 0.96),
    ('EST028', 'ISI-2026', 3, '2026-03-09', 18.3, 0.98),
    ('EST029', 'ISI-2026', 4, '2026-08-10', 13.6, 0.9),
    ('EST030', 'ISI-2026', 4, '2026-08-10', 10.4, 0.78),
    ('EST031', 'ISI-2026', 4, '2026-08-10', 15.6, 0.97),
    ('EST032', 'ISI-2026', 4, '2026-08-10', 17.9, 1.0),
    ('EST033', 'ISI-2026', 4, '2026-08-10', 14.2, 0.93),
    ('EST034', 'ISI-2026', 4, '2026-08-10', 16.7, 0.98),
    ('EST035', 'ELE-2026', 1, '2025-03-10', 17.6, 1.0),
    ('EST036', 'ELE-2026', 1, '2025-03-10', 17.8, 0.99),
    ('EST037', 'ELE-2026', 1, '2025-03-10', 13.5, 0.89),
    ('EST038', 'ELE-2026', 1, '2025-03-10', 13.6, 0.94),
    ('EST039', 'ELE-2026', 1, '2025-03-10', 12.5, 0.77),
    ('EST040', 'ELE-2026', 1, '2025-03-10', 18.9, 1.0),
    ('EST041', 'ELE-2026', 2, '2025-08-11', 17.4, 0.97),
    ('EST042', 'ELE-2026', 2, '2025-08-11', 15.5, 0.97),
    ('EST043', 'ELE-2026', 2, '2025-08-11', 18.1, 0.96),
    ('EST044', 'ELE-2026', 2, '2025-08-11', 18.8, 0.97),
    ('EST045', 'ELE-2026', 2, '2025-08-11', 17.4, 0.97),
    ('EST046', 'ELE-2026', 2, '2025-08-11', 18.9, 0.96),
    ('EST047', 'ELE-2026', 3, '2026-03-09', 16.1, 0.98),
    ('EST048', 'ELE-2026', 3, '2026-03-09', 16.8, 0.96),
    ('EST049', 'ELE-2026', 3, '2026-03-09', 18.0, 0.97),
    ('EST050', 'ELE-2026', 3, '2026-03-09', 18.4, 0.98),
    ('EST051', 'ELE-2026', 3, '2026-03-09', 18.1, 0.96),
    ('EST052', 'ELE-2026', 3, '2026-03-09', 16.6, 0.96),
    ('EST053', 'ELE-2026', 4, '2026-08-10', 15.0, 0.92),
    ('EST054', 'ELE-2026', 4, '2026-08-10', 14.8, 0.89),
    ('EST055', 'ELE-2026', 4, '2026-08-10', 15.6, 0.99),
    ('EST056', 'ELE-2026', 4, '2026-08-10', 17.4, 0.96),
    ('EST057', 'ELE-2026', 4, '2026-08-10', 16.4, 0.97),
    ('EST058', 'ELE-2026', 4, '2026-08-10', 13.7, 0.94),
    ('EST059', 'CIV-2026', 1, '2025-03-10', 17.4, 0.96),
    ('EST060', 'CIV-2026', 1, '2025-03-10', 18.0, 0.95),
    ('EST061', 'CIV-2026', 1, '2025-03-10', 11.7, 0.75),
    ('EST062', 'CIV-2026', 1, '2025-03-10', 15.3, 0.94),
    ('EST063', 'CIV-2026', 1, '2025-03-10', 16.2, 0.96),
    ('EST064', 'CIV-2026', 1, '2025-03-10', 12.2, 0.77),
    ('EST065', 'CIV-2026', 2, '2025-08-11', 17.2, 0.98),
    ('EST066', 'CIV-2026', 2, '2025-08-11', 15.9, 0.98),
    ('EST067', 'CIV-2026', 2, '2025-08-11', 18.3, 0.96),
    ('EST068', 'CIV-2026', 2, '2025-08-11', 17.7, 0.98),
    ('EST069', 'CIV-2026', 2, '2025-08-11', 12.0, 0.68),
    ('EST070', 'CIV-2026', 2, '2025-08-11', 13.8, 0.93),
    ('EST071', 'CIV-2026', 3, '2026-03-09', 16.6, 0.98),
    ('EST072', 'CIV-2026', 3, '2026-03-09', 14.5, 0.91),
    ('EST073', 'CIV-2026', 3, '2026-03-09', 15.8, 0.98),
    ('EST074', 'CIV-2026', 3, '2026-03-09', 17.4, 0.99),
    ('EST075', 'CIV-2026', 3, '2026-03-09', 18.8, 0.98),
    ('EST076', 'CIV-2026', 3, '2026-03-09', 16.1, 0.96),
    ('EST077', 'CIV-2026', 4, '2026-08-10', 16.5, 0.97),
    ('EST078', 'CIV-2026', 4, '2026-08-10', 17.5, 1.0),
    ('EST079', 'CIV-2026', 4, '2026-08-10', 14.9, 0.91),
    ('EST080', 'CIV-2026', 4, '2026-08-10', 13.6, 0.91),
    ('EST081', 'CIV-2026', 4, '2026-08-10', 16.0, 0.97),
    ('EST082', 'CIV-2026', 4, '2026-08-10', 15.7, 0.98),
    ('EST083', 'ECO-2026', 1, '2025-03-10', 18.6, 0.98),
    ('EST084', 'ECO-2026', 1, '2025-03-10', 13.9, 0.88),
    ('EST085', 'ECO-2026', 1, '2025-03-10', 17.4, 0.99),
    ('EST086', 'ECO-2026', 1, '2025-03-10', 11.8, 0.75),
    ('EST087', 'ECO-2026', 1, '2025-03-10', 18.3, 0.99),
    ('EST088', 'ECO-2026', 1, '2025-03-10', 16.1, 0.96),
    ('EST089', 'ECO-2026', 2, '2025-08-11', 15.9, 0.97),
    ('EST090', 'ECO-2026', 2, '2025-08-11', 17.2, 0.96),
    ('EST091', 'ECO-2026', 2, '2025-08-11', 12.8, 0.69),
    ('EST092', 'ECO-2026', 2, '2025-08-11', 15.1, 0.91),
    ('EST093', 'ECO-2026', 2, '2025-08-11', 15.8, 0.98),
    ('EST094', 'ECO-2026', 2, '2025-08-11', 14.8, 0.88),
    ('EST095', 'ECO-2026', 3, '2026-03-09', 15.1, 0.94),
    ('EST096', 'ECO-2026', 3, '2026-03-09', 11.1, 0.82),
    ('EST097', 'ECO-2026', 3, '2026-03-09', 17.8, 0.96),
    ('EST098', 'ECO-2026', 3, '2026-03-09', 15.0, 0.87),
    ('EST099', 'ECO-2026', 3, '2026-03-09', 18.1, 0.96),
    ('EST100', 'ECO-2026', 3, '2026-03-09', 16.0, 1.0),
    ('EST101', 'ECO-2026', 4, '2026-08-10', 15.9, 0.96),
    ('EST102', 'ECO-2026', 4, '2026-08-10', 16.5, 0.97),
    ('EST103', 'ECO-2026', 4, '2026-08-10', 10.6, 0.78),
    ('EST104', 'ECO-2026', 4, '2026-08-10', 16.3, 0.96),
    ('EST105', 'ECO-2026', 4, '2026-08-10', 16.8, 0.96),
    ('EST106', 'ECO-2026', 4, '2026-08-10', 16.2, 0.96),
    ('EST107', 'CON-2026', 1, '2025-03-10', 10.9, 0.69),
    ('EST108', 'CON-2026', 1, '2025-03-10', 18.6, 1.0),
    ('EST109', 'CON-2026', 1, '2025-03-10', 17.0, 0.98),
    ('EST110', 'CON-2026', 1, '2025-03-10', 18.6, 0.96),
    ('EST111', 'CON-2026', 1, '2025-03-10', 17.4, 1.0),
    ('EST112', 'CON-2026', 1, '2025-03-10', 17.7, 0.97),
    ('EST113', 'CON-2026', 2, '2025-08-11', 15.8, 0.96),
    ('EST114', 'CON-2026', 2, '2025-08-11', 14.0, 0.91),
    ('EST115', 'CON-2026', 2, '2025-08-11', 17.0, 1.0),
    ('EST116', 'CON-2026', 2, '2025-08-11', 17.0, 0.95),
    ('EST117', 'CON-2026', 2, '2025-08-11', 17.6, 0.99),
    ('EST118', 'CON-2026', 2, '2025-08-11', 12.6, 0.69),
    ('EST119', 'CON-2026', 3, '2026-03-09', 17.6, 0.96),
    ('EST120', 'CON-2026', 3, '2026-03-09', 18.5, 0.96),
    ('EST121', 'CON-2026', 3, '2026-03-09', 18.6, 0.96),
    ('EST122', 'CON-2026', 3, '2026-03-09', 16.9, 0.97),
    ('EST123', 'CON-2026', 3, '2026-03-09', 16.8, 0.95),
    ('EST124', 'CON-2026', 3, '2026-03-09', 17.6, 0.99),
    ('EST125', 'CON-2026', 4, '2026-08-10', 18.5, 0.99),
    ('EST126', 'CON-2026', 4, '2026-08-10', 18.5, 0.98),
    ('EST127', 'CON-2026', 4, '2026-08-10', 15.2, 0.89),
    ('EST128', 'CON-2026', 4, '2026-08-10', 11.3, 0.8),
    ('EST129', 'CON-2026', 4, '2026-08-10', 16.2, 0.95),
    ('EST130', 'CON-2026', 4, '2026-08-10', 12.9, 0.74),
    ('EST131', 'IND-2026', 1, '2025-03-10', 15.4, 0.91),
    ('EST132', 'IND-2026', 1, '2025-03-10', 14.3, 0.9),
    ('EST133', 'IND-2026', 1, '2025-03-10', 16.2, 0.96),
    ('EST134', 'IND-2026', 1, '2025-03-10', 18.3, 0.99),
    ('EST135', 'IND-2026', 1, '2025-03-10', 17.1, 0.96),
    ('EST136', 'IND-2026', 1, '2025-03-10', 18.3, 0.99),
    ('EST137', 'IND-2026', 2, '2025-08-11', 18.7, 0.96),
    ('EST138', 'IND-2026', 2, '2025-08-11', 15.8, 0.97),
    ('EST139', 'IND-2026', 2, '2025-08-11', 18.8, 0.95),
    ('EST140', 'IND-2026', 2, '2025-08-11', 18.4, 0.98),
    ('EST141', 'IND-2026', 2, '2025-08-11', 17.9, 0.98),
    ('EST142', 'IND-2026', 2, '2025-08-11', 16.7, 0.97),
    ('EST143', 'IND-2026', 3, '2026-03-09', 17.2, 0.99),
    ('EST144', 'IND-2026', 3, '2026-03-09', 13.9, 0.95),
    ('EST145', 'IND-2026', 3, '2026-03-09', 16.9, 0.99),
    ('EST146', 'IND-2026', 3, '2026-03-09', 16.5, 0.99),
    ('EST147', 'IND-2026', 3, '2026-03-09', 17.6, 0.99),
    ('EST148', 'IND-2026', 3, '2026-03-09', 17.4, 0.99),
    ('EST149', 'IND-2026', 4, '2026-08-10', 14.1, 0.9),
    ('EST150', 'IND-2026', 4, '2026-08-10', 12.5, 0.79),
    ('EST151', 'IND-2026', 4, '2026-08-10', 15.8, 0.98),
    ('EST152', 'IND-2026', 4, '2026-08-10', 16.6, 0.96),
    ('EST153', 'IND-2026', 4, '2026-08-10', 16.5, 1.0),
    ('EST154', 'IND-2026', 4, '2026-08-10', 11.2, 0.69);

INSERT INTO estudiante_plan (id_estudiante, id_plan, fecha_ingreso)
SELECT e.id_estudiante, p.id_plan, c.fecha
FROM carga_cohorte c
JOIN estudiante e ON e.codigo = c.codigo
JOIN plan_estudio p ON p.codigo = c.plan;

CREATE TEMP TABLE cohorte AS
SELECT e.id_estudiante, ep.id_estudiante_plan, ep.id_plan, c.ingreso, c.habilidad, c.asistencia
FROM carga_cohorte c
JOIN estudiante e ON e.codigo = c.codigo
JOIN estudiante_plan ep ON ep.id_estudiante = e.id_estudiante;

-- Orden de los periodos que se generan (la promoción k cursa el ciclo idx - k + 1)
CREATE TEMP TABLE orden_periodo (idx INT, codigo VARCHAR);
INSERT INTO orden_periodo VALUES (1, '2025-1'), (2, '2025-2'), (3, '2026-1'), (4, '2026-2');


-- =========================================================
-- 4. FUNCIONES AUXILIARES DE LA CARGA (temporales)
-- =========================================================

CREATE FUNCTION pg_temp.id_admin() RETURNS BIGINT LANGUAGE sql AS
$$ SELECT id_usuario FROM usuario WHERE nombre_usuario = 'cmendoza' $$;

CREATE FUNCTION pg_temp.id_periodo(p_codigo VARCHAR) RETURNS BIGINT LANGUAGE sql AS
$$ SELECT id_periodo FROM periodo_academico WHERE codigo = p_codigo $$;

CREATE FUNCTION pg_temp.usuario_docente(p_id_docente BIGINT) RETURNS BIGINT LANGUAGE sql AS
$$ SELECT id_usuario FROM usuario WHERE id_docente = p_id_docente $$;

-- Esquema estándar: PC1 20 % (sem. 4), EP 30 % (sem. 8), PC2 20 % (sem. 12), EF 30 % (sem. 16)
CREATE FUNCTION pg_temp.asegurar_esquema(p_plan_curso BIGINT, p_periodo BIGINT) RETURNS VOID LANGUAGE plpgsql AS
$$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM evaluacion_curso WHERE id_plan_curso = p_plan_curso AND id_periodo = p_periodo) THEN
        INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
        VALUES
            (p_plan_curso, p_periodo, 'PC1', 'Práctica Calificada 1', 20, 4, 1),
            (p_plan_curso, p_periodo, 'EP', 'Examen Parcial', 30, 8, 1),
            (p_plan_curso, p_periodo, 'PC2', 'Práctica Calificada 2', 20, 12, 1),
            (p_plan_curso, p_periodo, 'EF', 'Examen Final', 30, 16, 1);
    END IF;
END;
$$;

-- Sección A del curso en el periodo (código <CARRERA><100 + posición en la malla>-A, como ISI101-A).
-- Si no existe, busca un horario libre para la promoción (plan + ciclo) y un docente sin choques.
CREATE FUNCTION pg_temp.asegurar_seccion(p_plan_curso BIGINT, p_periodo BIGINT) RETURNS BIGINT LANGUAGE plpgsql AS
$$
DECLARE
    v_id BIGINT;
    v_pc RECORD;
    v_pos INT;
    v_codigo VARCHAR;
    v_horas INT[];
    v_pares INT[] := ARRAY[1,3, 2,4, 3,5, 1,4, 2,5, 4,6, 1,5, 2,6, 3,6];
    v_hora INT;
    v_i INT;
    v_d1 INT;
    v_d2 INT;
    v_docente BIGINT;
    v_encontrado BOOLEAN := FALSE;
BEGIN
    SELECT pc.id_plan, pc.ciclo, pc.cantidad_sesiones, ca.codigo AS carrera
    INTO v_pc
    FROM plan_curso pc
    JOIN plan_estudio pe ON pe.id_plan = pc.id_plan
    JOIN carrera ca ON ca.id_carrera = pe.id_carrera
    WHERE pc.id_plan_curso = p_plan_curso;

    SELECT t.pos INTO v_pos
    FROM (SELECT id_plan_curso, row_number() OVER (ORDER BY ciclo, id_plan_curso) AS pos
          FROM plan_curso WHERE id_plan = v_pc.id_plan) t
    WHERE t.id_plan_curso = p_plan_curso;

    v_codigo := v_pc.carrera || (100 + v_pos) || '-A';

    SELECT id_seccion INTO v_id
    FROM seccion
    WHERE id_plan_curso = p_plan_curso AND id_periodo = p_periodo AND codigo = v_codigo;
    IF FOUND THEN
        RETURN v_id;
    END IF;

    PERFORM pg_temp.asegurar_esquema(p_plan_curso, p_periodo);

    v_horas := CASE WHEN v_pc.ciclo % 2 = 1 THEN ARRAY[8, 10, 14, 16, 18] ELSE ARRAY[14, 16, 8, 10, 18] END;

    <<buscar>>
    FOREACH v_hora IN ARRAY v_horas LOOP
        FOR v_i IN 0 .. (array_length(v_pares, 1) / 2) - 1 LOOP
            v_d1 := v_pares[v_i * 2 + 1];
            v_d2 := CASE WHEN v_pc.cantidad_sesiones = 2 THEN v_pares[v_i * 2 + 2] END;

            -- Sin cruces con los otros cursos del mismo ciclo y plan
            CONTINUE WHEN EXISTS (
                SELECT 1
                FROM seccion_horario h
                JOIN seccion s ON s.id_seccion = h.id_seccion
                JOIN plan_curso pc ON pc.id_plan_curso = s.id_plan_curso
                WHERE s.id_periodo = p_periodo
                  AND pc.id_plan = v_pc.id_plan
                  AND pc.ciclo = v_pc.ciclo
                  AND h.dia_semana IN (v_d1, v_d2)
                  AND h.hora_inicio < make_time(v_hora + 2, 0, 0)
                  AND make_time(v_hora, 0, 0) < h.hora_fin);

            -- Docente libre en ese horario (con usuario activo para tomar asistencia), con menos secciones
            SELECT d.id_docente INTO v_docente
            FROM docente d
            JOIN usuario u ON u.id_docente = d.id_docente AND u.activo
            WHERE d.activo
              AND NOT EXISTS (
                  SELECT 1
                  FROM seccion_horario h
                  JOIN seccion s ON s.id_seccion = h.id_seccion
                  WHERE s.id_periodo = p_periodo
                    AND s.id_docente = d.id_docente
                    AND h.dia_semana IN (v_d1, v_d2)
                    AND h.hora_inicio < make_time(v_hora + 2, 0, 0)
                    AND make_time(v_hora, 0, 0) < h.hora_fin)
            ORDER BY (SELECT COUNT(*) FROM seccion s WHERE s.id_periodo = p_periodo AND s.id_docente = d.id_docente),
                     random()
            LIMIT 1;

            IF v_docente IS NOT NULL THEN
                v_encontrado := TRUE;
                EXIT buscar;
            END IF;
        END LOOP;
    END LOOP;

    IF NOT v_encontrado THEN
        RAISE EXCEPTION 'No hay horario ni docente libre para la sección %', v_codigo;
    END IF;

    INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo)
    VALUES (p_plan_curso, p_periodo, v_docente, v_codigo, 15)
    RETURNING id_seccion INTO v_id;

    INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin, aula)
    VALUES (v_id, v_d1, make_time(v_hora, 0, 0), make_time(v_hora + 2, 0, 0), 'Aula ' || v_pc.carrera || '-' || (100 + v_pos));

    IF v_d2 IS NOT NULL THEN
        INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin, aula)
        VALUES (v_id, v_d2, make_time(v_hora, 0, 0), make_time(v_hora + 2, 0, 0), 'Aula ' || v_pc.carrera || '-' || (100 + v_pos));
    END IF;

    UPDATE seccion SET estado = 'ABIERTA' WHERE id_seccion = v_id;
    RETURN v_id;
END;
$$;

-- Inscribe si la BD lo permite (cupo, cruces, prerrequisitos…); si no, lo omite
CREATE FUNCTION pg_temp.inscribir(p_matricula BIGINT, p_seccion BIGINT) RETURNS BOOLEAN LANGUAGE plpgsql AS
$$
BEGIN
    IF p_seccion IS NULL THEN
        RETURN FALSE;
    END IF;
    INSERT INTO detalle_matricula (id_matricula, id_seccion) VALUES (p_matricula, p_seccion);
    RETURN TRUE;
EXCEPTION
    WHEN raise_exception OR unique_violation THEN
        RETURN FALSE;
END;
$$;

-- Secciones y matrículas de las promociones en el periodo idx
CREATE FUNCTION pg_temp.matricular_periodo(p_idx INT) RETURNS VOID LANGUAGE plpgsql AS
$$
DECLARE
    v_periodo periodo_academico%ROWTYPE;
    v_pc RECORD;
    v_est RECORD;
    v_matricula BIGINT;
    v_seccion BIGINT;
    v_ciclo INT;
BEGIN
    SELECT * INTO v_periodo
    FROM periodo_academico
    WHERE codigo = (SELECT codigo FROM orden_periodo WHERE idx = p_idx);

    FOR v_pc IN
        SELECT DISTINCT p.id_plan, p.ciclo, p.id_plan_curso
        FROM cohorte c
        JOIN plan_curso p ON p.id_plan = c.id_plan AND p.ciclo = p_idx - c.ingreso + 1
        WHERE c.ingreso <= p_idx
        ORDER BY p.id_plan, p.ciclo, p.id_plan_curso
    LOOP
        PERFORM pg_temp.asegurar_seccion(v_pc.id_plan_curso, v_periodo.id_periodo);
    END LOOP;

    FOR v_est IN SELECT * FROM cohorte WHERE ingreso <= p_idx ORDER BY id_estudiante LOOP
        v_ciclo := p_idx - v_est.ingreso + 1;

        INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, estado, registrado_por)
        VALUES (v_est.id_estudiante_plan, v_periodo.id_periodo,
                v_periodo.inicio_matricula + (v_est.id_estudiante % 20)::INT, 'CONFIRMADA', pg_temp.id_admin())
        RETURNING id_matricula INTO v_matricula;

        -- Cursos de su ciclo
        FOR v_pc IN SELECT id_plan_curso FROM plan_curso WHERE id_plan = v_est.id_plan AND ciclo = v_ciclo ORDER BY id_plan_curso LOOP
            SELECT id_seccion INTO v_seccion
            FROM seccion
            WHERE id_plan_curso = v_pc.id_plan_curso AND id_periodo = v_periodo.id_periodo AND estado = 'ABIERTA'
            ORDER BY codigo
            LIMIT 1;
            PERFORM pg_temp.inscribir(v_matricula, v_seccion);
        END LOOP;

        -- Recupera los cursos desaprobados que aún no aprueba, si se dictan en el periodo
        FOR v_pc IN
            SELECT DISTINCT s.id_plan_curso
            FROM detalle_matricula dm
            JOIN matricula m ON m.id_matricula = dm.id_matricula
            JOIN seccion s ON s.id_seccion = dm.id_seccion
            JOIN v_resultado_curso r ON r.id_detalle = dm.id_detalle
            WHERE m.id_estudiante_plan = v_est.id_estudiante_plan
              AND r.resultado = 'DESAPROBADO'
              AND NOT EXISTS (
                  SELECT 1
                  FROM detalle_matricula dm2
                  JOIN matricula m2 ON m2.id_matricula = dm2.id_matricula
                  JOIN seccion s2 ON s2.id_seccion = dm2.id_seccion
                  JOIN v_resultado_curso r2 ON r2.id_detalle = dm2.id_detalle
                  WHERE m2.id_estudiante_plan = v_est.id_estudiante_plan
                    AND s2.id_plan_curso = s.id_plan_curso
                    AND r2.resultado = 'APROBADO')
        LOOP
            SELECT id_seccion INTO v_seccion
            FROM seccion
            WHERE id_plan_curso = v_pc.id_plan_curso AND id_periodo = v_periodo.id_periodo AND estado = 'ABIERTA'
            ORDER BY codigo
            LIMIT 1;
            PERFORM pg_temp.inscribir(v_matricula, v_seccion);
        END LOOP;
    END LOOP;
END;
$$;

-- Notas de las promociones en las evaluaciones hasta p_hasta (las registra el docente de la sección)
CREATE FUNCTION pg_temp.calificar_periodo(p_idx INT, p_hasta DATE) RETURNS VOID LANGUAGE plpgsql AS
$$
DECLARE
    v_r RECORD;
BEGIN
    FOR v_r IN
        SELECT dm.id_detalle, v.id_evaluacion, v.fecha_efectiva, s.id_docente, c.habilidad
        FROM detalle_matricula dm
        JOIN matricula m ON m.id_matricula = dm.id_matricula
        JOIN cohorte c ON c.id_estudiante_plan = m.id_estudiante_plan
        JOIN seccion s ON s.id_seccion = dm.id_seccion
        JOIN v_evaluacion_seccion v ON v.id_seccion = s.id_seccion
        WHERE m.id_periodo = pg_temp.id_periodo((SELECT codigo FROM orden_periodo WHERE idx = p_idx))
          AND dm.estado = 'INSCRITO'
          AND v.fecha_efectiva <= p_hasta
        ORDER BY dm.id_detalle, v.fecha_efectiva, v.id_evaluacion
    LOOP
        INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por, registrado_en)
        VALUES (v_r.id_detalle, v_r.id_evaluacion,
                GREATEST(0, LEAST(20, ROUND(v_r.habilidad + (random() * 6 - 3)))),
                pg_temp.usuario_docente(v_r.id_docente),
                (v_r.fecha_efectiva + 3) + TIME '18:00')
        ON CONFLICT (id_detalle, id_evaluacion) DO NOTHING;
    END LOOP;
END;
$$;


-- =========================================================
-- 5. SECCIONES Y MATRÍCULAS QUE YA EXISTÍAN
-- =========================================================

-- 2026-1: Matemática 1 (ISI106-A), solo examen final
INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
SELECT pc.id_plan_curso, pg_temp.id_periodo('2026-1'), 'EF', 'Examen Final', 100, 16, 1
FROM plan_curso pc JOIN curso c ON c.id_curso = pc.id_curso JOIN plan_estudio p ON p.id_plan = pc.id_plan
WHERE p.codigo = 'ISI-2026' AND c.codigo = 'ISI006';

-- 2026-2: Introducción a la Vida Universitaria (ISI101-A)
INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
SELECT pc.id_plan_curso, pg_temp.id_periodo('2026-2'), v.codigo, v.nombre, v.peso, v.semana, 1
FROM plan_curso pc JOIN curso c ON c.id_curso = pc.id_curso JOIN plan_estudio p ON p.id_plan = pc.id_plan
CROSS JOIN (VALUES ('PC1', 'Práctica Calificada 1', 20, 4), ('EP', 'Examen Parcial', 30, 8),
                   ('PC2', 'Práctica Calificada 2', 20, 12), ('EF', 'Examen Final', 30, 16)) AS v(codigo, nombre, peso, semana)
WHERE p.codigo = 'ISI-2026' AND c.codigo = 'ISI001';

-- 2027-1: examen parcial 40 % y final 60 % en ISI001, ISI002 e ISI010
INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
SELECT pc.id_plan_curso, pg_temp.id_periodo('2027-1'), v.codigo, v.nombre, v.peso, v.semana, 1
FROM plan_curso pc JOIN curso c ON c.id_curso = pc.id_curso JOIN plan_estudio p ON p.id_plan = pc.id_plan
CROSS JOIN (VALUES ('EP', 'Examen Parcial', 40, 8), ('EF', 'Examen Final', 60, 16)) AS v(codigo, nombre, peso, semana)
WHERE p.codigo = 'ISI-2026' AND c.codigo IN ('ISI001', 'ISI002', 'ISI010');

INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo)
SELECT pc.id_plan_curso, pg_temp.id_periodo(v.periodo), d.id_docente, v.seccion, v.cupo
FROM (VALUES
    ('2026-1', 'ISI006', 'ISI106-A', 'DOC004', 30),
    ('2026-2', 'ISI001', 'ISI101-A', 'DOC001', 30),
    ('2027-1', 'ISI001', 'ISI101-A', 'DOC005', 1),
    ('2027-1', 'ISI001', 'ISI101-B', 'DOC006', 30),
    ('2027-1', 'ISI002', 'ISI102-A', 'DOC007', 30),
    ('2027-1', 'ISI010', 'ISI110-A', 'DOC008', 30)
) AS v(periodo, curso, seccion, docente, cupo)
JOIN curso c ON c.codigo = v.curso
JOIN plan_estudio p ON p.codigo = 'ISI-2026'
JOIN plan_curso pc ON pc.id_plan = p.id_plan AND pc.id_curso = c.id_curso
JOIN docente d ON d.codigo = v.docente;

INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin, aula, modalidad)
SELECT s.id_seccion, v.dia, v.inicio::time, v.fin::time, v.aula, 'PRESENCIAL'
FROM (VALUES
    ('2026-1', 'ISI106-A', 2, '08:00', '10:00', 'Aula 204'),
    ('2026-1', 'ISI106-A', 4, '08:00', '10:00', 'Aula 204'),
    ('2026-2', 'ISI101-A', 1, '08:00', '10:00', 'Aula 101'),
    ('2026-2', 'ISI101-A', 3, '08:00', '10:00', 'Aula 101'),
    ('2027-1', 'ISI101-A', 1, '08:00', '10:00', 'Aula 101'),
    ('2027-1', 'ISI101-A', 3, '08:00', '10:00', 'Aula 101'),
    ('2027-1', 'ISI101-B', 2, '14:00', '16:00', 'Aula 102'),
    ('2027-1', 'ISI101-B', 4, '14:00', '16:00', 'Aula 102'),
    ('2027-1', 'ISI102-A', 1, '09:00', '11:00', 'Aula 103'),
    ('2027-1', 'ISI102-A', 5, '08:00', '10:00', 'Aula 103'),
    ('2027-1', 'ISI110-A', 2, '10:00', '12:00', 'Aula 204'),
    ('2027-1', 'ISI110-A', 4, '10:00', '12:00', 'Aula 204')
) AS v(periodo, seccion, dia, inicio, fin, aula)
JOIN seccion s ON s.codigo = v.seccion AND s.id_periodo = pg_temp.id_periodo(v.periodo);

UPDATE seccion SET estado = 'ABIERTA' WHERE estado = 'BORRADOR';

-- Matrículas originales de EST001 y EST002 (2026-1 y 2026-2)
INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, estado, registrado_por)
SELECT ep.id_estudiante_plan, pg_temp.id_periodo(v.periodo), v.fecha::date, 'CONFIRMADA', pg_temp.id_admin()
FROM (VALUES ('EST001', '2026-1', '2026-03-02'), ('EST002', '2026-1', '2026-03-02'),
             ('EST001', '2026-2', '2026-08-10'), ('EST002', '2026-2', '2026-08-10')) AS v(estudiante, periodo, fecha)
JOIN estudiante e ON e.codigo = v.estudiante
JOIN estudiante_plan ep ON ep.id_estudiante = e.id_estudiante;

INSERT INTO detalle_matricula (id_matricula, id_seccion)
SELECT m.id_matricula, s.id_seccion
FROM matricula m
JOIN periodo_academico p ON p.id_periodo = m.id_periodo
JOIN seccion s ON s.id_periodo = p.id_periodo
               AND s.codigo = CASE p.codigo WHEN '2026-1' THEN 'ISI106-A' ELSE 'ISI101-A' END
WHERE p.codigo IN ('2026-1', '2026-2');


-- =========================================================
-- 6. PERIODOS 2025-1 A 2026-2: SECCIONES, MATRÍCULAS Y NOTAS
-- =========================================================

-- Carga histórica de notas: sin validación de plazo ni auditoría (se reactivan al final del bloque)
ALTER TABLE calificacion DISABLE TRIGGER trg_validar_plazo_calificacion;
ALTER TABLE calificacion DISABLE TRIGGER trg_auditar_calificacion;

SELECT pg_temp.matricular_periodo(1);
SELECT pg_temp.calificar_periodo(1, DATE '2099-12-31');
UPDATE periodo_academico SET estado = 'CERRADO' WHERE codigo = '2025-1';

SELECT pg_temp.matricular_periodo(2);
SELECT pg_temp.calificar_periodo(2, DATE '2099-12-31');
UPDATE periodo_academico SET estado = 'CERRADO' WHERE codigo = '2025-2';

SELECT pg_temp.matricular_periodo(3);
SELECT pg_temp.calificar_periodo(3, DATE '2099-12-31');

-- Notas originales de Matemática 1 (2026-1): EST001 desaprobó (9) y EST002 aprobó (17)
INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por, registrado_en, motivo_cambio)
SELECT dm.id_detalle, ev.id_evaluacion, v.nota, pg_temp.id_admin(), TIMESTAMPTZ '2026-11-28 15:34', 'Carga del escenario de pruebas'
FROM (VALUES ('EST001', 9), ('EST002', 17)) AS v(estudiante, nota)
JOIN estudiante e ON e.codigo = v.estudiante
JOIN estudiante_plan ep ON ep.id_estudiante = e.id_estudiante
JOIN matricula m ON m.id_estudiante_plan = ep.id_estudiante_plan AND m.id_periodo = pg_temp.id_periodo('2026-1')
JOIN detalle_matricula dm ON dm.id_matricula = m.id_matricula
JOIN seccion s ON s.id_seccion = dm.id_seccion AND s.codigo = 'ISI106-A'
JOIN evaluacion ev ON ev.id_seccion = s.id_seccion;

UPDATE periodo_academico SET estado = 'CERRADO' WHERE codigo = '2026-1';

-- 2026-2 (en curso): notas de las evaluaciones cuyo plazo ya venció
SELECT pg_temp.matricular_periodo(4);
SELECT pg_temp.calificar_periodo(4, CURRENT_DATE - 8);

-- Notas originales de ISI101-A (2026-2)
INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por, registrado_en)
SELECT dm.id_detalle, ev.id_evaluacion, v.nota, pg_temp.id_admin(), v.registrado::timestamptz
FROM (VALUES ('EST001', 'PC1', 0, '2026-10-25 10:00'), ('EST001', 'EP', 12, '2026-10-28 10:00'),
             ('EST001', 'PC2', 18, '2026-10-28 10:05'), ('EST001', 'EF', 20, '2026-11-27 23:55'),
             ('EST002', 'EF', 20, '2026-11-28 00:35')) AS v(estudiante, evaluacion, nota, registrado)
JOIN estudiante e ON e.codigo = v.estudiante
JOIN estudiante_plan ep ON ep.id_estudiante = e.id_estudiante
JOIN matricula m ON m.id_estudiante_plan = ep.id_estudiante_plan AND m.id_periodo = pg_temp.id_periodo('2026-2')
JOIN detalle_matricula dm ON dm.id_matricula = m.id_matricula
JOIN seccion s ON s.id_seccion = dm.id_seccion AND s.codigo = 'ISI101-A'
JOIN evaluacion ev ON ev.id_seccion = s.id_seccion
JOIN evaluacion_curso ec ON ec.id_evaluacion_curso = ev.id_evaluacion_curso AND ec.codigo = v.evaluacion;

ALTER TABLE calificacion ENABLE TRIGGER trg_validar_plazo_calificacion;
ALTER TABLE calificacion ENABLE TRIGGER trg_auditar_calificacion;

-- Matrícula de EST005 en 2026-2: se retiró de ISI101-A y la matrícula quedó anulada
INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, estado, registrado_por)
SELECT ep.id_estudiante_plan, pg_temp.id_periodo('2026-2'), DATE '2026-08-14', 'REGISTRADA', pg_temp.id_admin()
FROM estudiante e JOIN estudiante_plan ep ON ep.id_estudiante = e.id_estudiante
WHERE e.codigo = 'EST005';

INSERT INTO detalle_matricula (id_matricula, id_seccion)
SELECT m.id_matricula, s.id_seccion
FROM matricula m
JOIN estudiante_plan ep ON ep.id_estudiante_plan = m.id_estudiante_plan
JOIN estudiante e ON e.id_estudiante = ep.id_estudiante AND e.codigo = 'EST005'
JOIN seccion s ON s.id_periodo = m.id_periodo AND s.codigo = 'ISI101-A'
WHERE m.id_periodo = pg_temp.id_periodo('2026-2');

UPDATE detalle_matricula dm SET estado = 'RETIRADO', fecha_retiro = DATE '2026-11-28'
FROM matricula m
JOIN estudiante_plan ep ON ep.id_estudiante_plan = m.id_estudiante_plan
JOIN estudiante e ON e.id_estudiante = ep.id_estudiante AND e.codigo = 'EST005'
WHERE dm.id_matricula = m.id_matricula;

UPDATE matricula m SET estado = 'ANULADA'
FROM estudiante_plan ep
JOIN estudiante e ON e.id_estudiante = ep.id_estudiante AND e.codigo = 'EST005'
WHERE m.id_estudiante_plan = ep.id_estudiante_plan;

-- Historial de cambios de docente de ISI101-A (2026-2)
INSERT INTO seccion_docente_historial (id_seccion, id_docente_anterior, id_docente_nuevo, motivo, cambiado_por, cambiado_en)
SELECT s.id_seccion, da.id_docente, dn.id_docente, v.motivo, pg_temp.id_admin(), v.cuando::timestamptz
FROM (VALUES ('DOC001', 'DOC002', 'despido', '2026-11-28 23:49'),
             ('DOC002', 'DOC001', 'recambio', '2026-11-28 23:50')) AS v(anterior, nuevo, motivo, cuando)
JOIN seccion s ON s.codigo = 'ISI101-A' AND s.id_periodo = pg_temp.id_periodo('2026-2')
JOIN docente da ON da.codigo = v.anterior
JOIN docente dn ON dn.codigo = v.nuevo;

-- 2026-2 pasa a EN_CURSO
UPDATE periodo_academico SET estado = 'EN_CURSO' WHERE codigo = '2026-2';


-- =========================================================
-- 7. ASISTENCIA Y NOTAS EN PLAZO DEL PERIODO EN CURSO
-- =========================================================

-- Una sesión por cada clase ya dictada; cada alumno asiste según su asistencia esperada
DO $$
DECLARE
    v_s RECORD;
    v_h RECORD;
    v_fecha DATE;
    v_sesion BIGINT;
    v_usuario BIGINT;
BEGIN
    FOR v_s IN
        SELECT se.id_seccion, se.id_docente, p.fecha_inicio
        FROM seccion se
        JOIN periodo_academico p ON p.id_periodo = se.id_periodo
        WHERE p.codigo = '2026-2' AND se.estado = 'ABIERTA'
        ORDER BY se.id_seccion
    LOOP
        v_usuario := pg_temp.usuario_docente(v_s.id_docente);
        FOR v_h IN SELECT id_horario, dia_semana FROM seccion_horario WHERE id_seccion = v_s.id_seccion LOOP
            v_fecha := v_s.fecha_inicio + ((v_h.dia_semana - EXTRACT(ISODOW FROM v_s.fecha_inicio)::INT + 7) % 7);
            WHILE v_fecha < CURRENT_DATE LOOP
                v_sesion := fn_abrir_asistencia(v_s.id_seccion, v_h.id_horario, v_fecha,
                                                'Sesión del ' || to_char(v_fecha, 'DD/MM'), v_usuario);
                UPDATE asistencia a
                SET asistio = random() < COALESCE(c.asistencia, 0.92)
                FROM detalle_matricula dm
                JOIN matricula m ON m.id_matricula = dm.id_matricula
                LEFT JOIN cohorte c ON c.id_estudiante_plan = m.id_estudiante_plan
                WHERE a.id_sesion = v_sesion
                  AND dm.id_detalle = a.id_detalle;
                PERFORM fn_cerrar_asistencia(v_sesion, v_usuario);
                v_fecha := v_fecha + 7;
            END LOOP;
        END LOOP;
    END LOOP;
END;
$$;

-- Evaluaciones con el plazo abierto hoy: la mitad de las secciones ya registró sus notas
DO $$
DECLARE
    v_r RECORD;
BEGIN
    FOR v_r IN
        SELECT dm.id_detalle, v.id_evaluacion, s.id_docente, c.habilidad
        FROM detalle_matricula dm
        JOIN matricula m ON m.id_matricula = dm.id_matricula
        JOIN cohorte c ON c.id_estudiante_plan = m.id_estudiante_plan
        JOIN seccion s ON s.id_seccion = dm.id_seccion
        JOIN v_evaluacion_seccion v ON v.id_seccion = s.id_seccion
        WHERE m.id_periodo = pg_temp.id_periodo('2026-2')
          AND dm.estado = 'INSCRITO'
          AND CURRENT_DATE BETWEEN v.fecha_efectiva AND v.fecha_efectiva + 7
          AND s.id_seccion % 2 = 0
        ORDER BY dm.id_detalle
    LOOP
        INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por)
        VALUES (v_r.id_detalle, v_r.id_evaluacion,
                GREATEST(0, LEAST(20, ROUND(v_r.habilidad + (random() * 6 - 3)))),
                pg_temp.usuario_docente(v_r.id_docente))
        ON CONFLICT (id_detalle, id_evaluacion) DO NOTHING;
    END LOOP;
END;
$$;


-- =========================================================
-- 8. MATRÍCULAS DE 2027-1 QUE YA EXISTÍAN (matrícula abierta)
-- =========================================================

INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, estado, registrado_por)
SELECT ep.id_estudiante_plan, pg_temp.id_periodo('2027-1'), DATE '2026-11-28', v.estado, pg_temp.id_admin()
FROM (VALUES ('EST003', 'REGISTRADA'), ('EST004', 'REGISTRADA'), ('EST001', 'REGISTRADA'), ('EST002', 'CONFIRMADA')) AS v(estudiante, estado)
JOIN estudiante e ON e.codigo = v.estudiante
JOIN estudiante_plan ep ON ep.id_estudiante = e.id_estudiante;

INSERT INTO detalle_matricula (id_matricula, id_seccion)
SELECT m.id_matricula, s.id_seccion
FROM (VALUES ('EST003', 'ISI101-A'), ('EST004', 'ISI101-B'), ('EST004', 'ISI102-A'), ('EST001', 'ISI101-B'),
             ('EST002', 'ISI101-B'), ('EST002', 'ISI102-A'), ('EST002', 'ISI110-A')) AS v(estudiante, seccion)
JOIN estudiante e ON e.codigo = v.estudiante
JOIN estudiante_plan ep ON ep.id_estudiante = e.id_estudiante
JOIN matricula m ON m.id_estudiante_plan = ep.id_estudiante_plan AND m.id_periodo = pg_temp.id_periodo('2027-1')
JOIN seccion s ON s.id_periodo = m.id_periodo AND s.codigo = v.seccion;


-- =========================================================
-- 9. SOLICITUDES DE REPROGRAMACIÓN (2026-2)
-- =========================================================

DO $$
DECLARE
    v_s RECORD;
    v_n INT := 0;
    v_fecha DATE;
    v_id BIGINT;
    v_ev BIGINT;
    v_usuario BIGINT;
BEGIN
    -- Tres clases próximas: una pendiente, una aprobada y una rechazada
    FOR v_s IN
        SELECT se.id_seccion, se.id_docente, h.id_horario, h.dia_semana, h.hora_inicio, h.hora_fin
        FROM seccion se
        JOIN periodo_academico p ON p.id_periodo = se.id_periodo
        JOIN LATERAL (SELECT * FROM seccion_horario WHERE id_seccion = se.id_seccion ORDER BY dia_semana LIMIT 1) h ON TRUE
        WHERE p.codigo = '2026-2' AND se.estado = 'ABIERTA' AND se.codigo <> 'ISI101-A'
        ORDER BY se.id_seccion
        LIMIT 3
    LOOP
        v_n := v_n + 1;
        v_usuario := pg_temp.usuario_docente(v_s.id_docente);
        v_fecha := CURRENT_DATE + 1 + ((v_s.dia_semana - EXTRACT(ISODOW FROM CURRENT_DATE + 1)::INT + 7) % 7);
        BEGIN
            INSERT INTO solicitud_reprogramacion (tipo, id_horario, fecha_original, fecha_nueva, hora_inicio_nueva,
                                                  hora_fin_nueva, motivo, solicitado_por)
            VALUES ('CLASE', v_s.id_horario, v_fecha, v_fecha + 2, TIME '16:00',
                    TIME '16:00' + (v_s.hora_fin - v_s.hora_inicio),
                    CASE v_n WHEN 1 THEN 'Participación en congreso académico'
                             WHEN 2 THEN 'Cita médica programada'
                             ELSE 'Capacitación docente obligatoria' END,
                    v_usuario)
            RETURNING id_solicitud INTO v_id;

            IF v_n = 2 THEN
                UPDATE solicitud_reprogramacion
                SET estado = 'APROBADA', resuelto_por = pg_temp.id_admin(), comentario_resolucion = 'Aprobado: coordinar el aula con secretaría.'
                WHERE id_solicitud = v_id;
            ELSIF v_n = 3 THEN
                UPDATE solicitud_reprogramacion
                SET estado = 'RECHAZADA', resuelto_por = pg_temp.id_admin(), comentario_resolucion = 'La nueva fecha coincide con el examen de otro curso.'
                WHERE id_solicitud = v_id;
            END IF;
        EXCEPTION WHEN raise_exception THEN
            RAISE NOTICE 'Solicitud de clase omitida: %', SQLERRM;
        END;
    END LOOP;

    -- Un examen final sin notas: pendiente de reprogramar
    SELECT v.id_evaluacion, se.id_docente INTO v_ev, v_usuario
    FROM v_evaluacion_seccion v
    JOIN seccion se ON se.id_seccion = v.id_seccion
    WHERE se.id_periodo = pg_temp.id_periodo('2026-2')
      AND se.estado = 'ABIERTA'
      AND v.codigo = 'EF'
      AND NOT EXISTS (SELECT 1 FROM calificacion c WHERE c.id_evaluacion = v.id_evaluacion)
    ORDER BY se.id_seccion
    LIMIT 1;

    IF v_ev IS NOT NULL THEN
        BEGIN
            INSERT INTO solicitud_reprogramacion (tipo, id_evaluacion, fecha_original, fecha_nueva, motivo, solicitado_por)
            VALUES ('EVALUACION', v_ev, CURRENT_DATE, CURRENT_DATE + 7, 'Feriado nacional: se propone mover el examen final',
                    pg_temp.usuario_docente(v_usuario));
        EXCEPTION WHEN raise_exception THEN
            RAISE NOTICE 'Solicitud de evaluación omitida: %', SQLERRM;
        END;
    END IF;
END;
$$;

COMMIT;

-- Resumen
SELECT 'carreras' AS dato, COUNT(*) AS cantidad FROM carrera
UNION ALL SELECT 'planes de estudio', COUNT(*) FROM plan_estudio
UNION ALL SELECT 'cursos', COUNT(*) FROM curso
UNION ALL SELECT 'cursos en mallas', COUNT(*) FROM plan_curso
UNION ALL SELECT 'prerrequisitos', COUNT(*) FROM plan_curso_prerrequisito
UNION ALL SELECT 'docentes', COUNT(*) FROM docente
UNION ALL SELECT 'estudiantes', COUNT(*) FROM estudiante
UNION ALL SELECT 'usuarios', COUNT(*) FROM usuario
UNION ALL SELECT 'periodos', COUNT(*) FROM periodo_academico
UNION ALL SELECT 'secciones', COUNT(*) FROM seccion
UNION ALL SELECT 'matrículas', COUNT(*) FROM matricula
UNION ALL SELECT 'cursos inscritos', COUNT(*) FROM detalle_matricula
UNION ALL SELECT 'calificaciones', COUNT(*) FROM calificacion
UNION ALL SELECT 'sesiones de clase', COUNT(*) FROM sesion_clase
UNION ALL SELECT 'registros de asistencia', COUNT(*) FROM asistencia
UNION ALL SELECT 'solicitudes de reprogramación', COUNT(*) FROM solicitud_reprogramacion;

\echo '=== DATOS COMPLETOS CARGADOS ==='
