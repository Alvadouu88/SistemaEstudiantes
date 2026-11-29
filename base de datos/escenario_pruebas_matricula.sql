-- =========================================================
-- ESCENARIO DE PRUEBAS: MATRÍCULA (cupo, cruces, curso repetido y prerrequisitos)
--
-- Datos de prueba que se CONSERVAN (no es una transacción revertida).
-- Ejecutar una sola vez sobre una BD con migraciones 01–04 + inserts.sql.
--
-- * Malla: prerrequisitos reales del ciclo 1 al 2
--     Matemática 2 (ISI010) <- Matemática 1 (ISI006)
--     Inglés 2 (ISI008)     <- Inglés 1 (ISI003)
--     Redacción 2 (ISI009)  <- Redacción 1 (ISI004)
-- * Periodo 2026-1 (CERRADO): Matemática 1, sección ISI106-A.
--     EST002 aprobó (17) y EST001 desaprobó (9).
-- * Periodo 2027-1 (PLANIFICADO), matrícula del 16/11/2026 al 12/03/2027,
--   secciones abiertas para matricular:
--     ISI101-A  Introducción a la Vida Universitaria  cupo 1   lun/mié 08–10
--     ISI101-B  Introducción a la Vida Universitaria  cupo 30  mar/jue 14–16
--     ISI102-A  Individuo y Medio Ambiente            cupo 30  lun 09–11, vie 08–10  (cruza con ISI101-A)
--     ISI110-A  Matemática 2                          cupo 30  mar/jue 10–12         (exige Matemática 1)
--
-- Casos que se prueban desde /matriculas en 2027-1:
--   EST003 en ISI101-A                    -> se inscribe (llena el cupo)
--   EST004 en ISI101-A                    -> "La sección no tiene cupos disponibles (1 de 1)."
--   EST003 en ISI101-B                    -> "ya está inscrito en otra sección de este curso"
--   EST003 en ISI102-A                    -> "Cruce de horario con Introducción a la Vida Universitaria (lunes de 08:00 a 10:00)."
--   EST001 en ISI110-A                    -> "Falta aprobar el prerrequisito: Matemática 1."
--   EST002 en ISI110-A                    -> se inscribe
-- =========================================================

\set ON_ERROR_STOP on

BEGIN;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM periodo_academico WHERE codigo IN ('2026-1', '2027-1')) THEN
        RAISE EXCEPTION 'El escenario ya está cargado (existen los periodos 2026-1 o 2027-1).';
    END IF;
END;
$$;

-- Usuario administrador que registra los datos
CREATE TEMP TABLE admin_escenario AS
SELECT u.id_usuario
FROM usuario u
INNER JOIN usuario_rol ur ON ur.id_usuario = u.id_usuario
INNER JOIN rol r ON r.id_rol = ur.id_rol
WHERE r.codigo = 'ADMINISTRADOR'
ORDER BY u.id_usuario
LIMIT 1;

-- Curso del plan ISI-2026 por código de curso
CREATE TEMP TABLE pc AS
SELECT c.codigo, p.id_plan_curso
FROM plan_curso p
INNER JOIN curso c ON c.id_curso = p.id_curso
INNER JOIN plan_estudio pe ON pe.id_plan = p.id_plan
WHERE pe.codigo = 'ISI-2026';


-- 1. PRERREQUISITOS DE LA MALLA ------------------------------
INSERT INTO plan_curso_prerrequisito (id_plan_curso, id_plan_curso_requisito)
SELECT a.id_plan_curso, b.id_plan_curso
FROM (VALUES ('ISI010', 'ISI006'), ('ISI008', 'ISI003'), ('ISI009', 'ISI004')) AS r(curso, requisito)
INNER JOIN pc a ON a.codigo = r.curso
INNER JOIN pc b ON b.codigo = r.requisito
ON CONFLICT DO NOTHING;


-- 2. PERIODO 2026-1: MATEMÁTICA 1 ----------------------------
INSERT INTO periodo_academico (codigo, fecha_inicio, fecha_fin, inicio_matricula, fin_matricula)
VALUES ('2026-1', '2026-03-16', '2026-07-17', '2026-02-16', '2026-03-13');

INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
SELECT pc.id_plan_curso, p.id_periodo, 'EF', 'Examen Final', 100, 16, 1
FROM pc, periodo_academico p
WHERE pc.codigo = 'ISI006' AND p.codigo = '2026-1';

INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo)
SELECT pc.id_plan_curso, p.id_periodo, (SELECT id_docente FROM docente WHERE codigo = 'DOC004'), 'ISI106-A', 30
FROM pc, periodo_academico p
WHERE pc.codigo = 'ISI006' AND p.codigo = '2026-1';

INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin, aula)
SELECT s.id_seccion, d.dia, TIME '08:00', TIME '10:00', 'Aula 204'
FROM seccion s
INNER JOIN periodo_academico p ON p.id_periodo = s.id_periodo AND p.codigo = '2026-1'
CROSS JOIN (VALUES (2), (4)) AS d(dia)
WHERE s.codigo = 'ISI106-A';

UPDATE seccion SET estado = 'ABIERTA'
WHERE codigo = 'ISI106-A'
  AND id_periodo = (SELECT id_periodo FROM periodo_academico WHERE codigo = '2026-1');

INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, estado, registrado_por)
SELECT ep.id_estudiante_plan, p.id_periodo, DATE '2026-03-02', 'CONFIRMADA', (SELECT id_usuario FROM admin_escenario)
FROM estudiante_plan ep
INNER JOIN estudiante e ON e.id_estudiante = ep.id_estudiante
CROSS JOIN periodo_academico p
WHERE e.codigo IN ('EST001', 'EST002')
  AND ep.estado = 'ACTIVO'
  AND p.codigo = '2026-1';

INSERT INTO detalle_matricula (id_matricula, id_seccion)
SELECT m.id_matricula, s.id_seccion
FROM matricula m
INNER JOIN periodo_academico p ON p.id_periodo = m.id_periodo AND p.codigo = '2026-1'
INNER JOIN seccion s ON s.id_periodo = p.id_periodo AND s.codigo = 'ISI106-A';

-- Notas fuera de plazo: las registra el administrador con motivo
INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por, motivo_cambio)
SELECT dm.id_detalle, ev.id_evaluacion,
       CASE e.codigo WHEN 'EST002' THEN 17 ELSE 9 END,
       (SELECT id_usuario FROM admin_escenario), 'Carga del escenario de pruebas'
FROM detalle_matricula dm
INNER JOIN matricula m ON m.id_matricula = dm.id_matricula
INNER JOIN estudiante_plan ep ON ep.id_estudiante_plan = m.id_estudiante_plan
INNER JOIN estudiante e ON e.id_estudiante = ep.id_estudiante
INNER JOIN seccion s ON s.id_seccion = dm.id_seccion AND s.codigo = 'ISI106-A'
INNER JOIN evaluacion ev ON ev.id_seccion = s.id_seccion;

-- Al cerrar el periodo, sus secciones pasan a CERRADA (migración 04)
UPDATE periodo_academico SET estado = 'CERRADO' WHERE codigo = '2026-1';


-- 3. PERIODO 2027-1: SECCIONES PARA MATRICULAR ---------------
INSERT INTO periodo_academico (codigo, fecha_inicio, fecha_fin, inicio_matricula, fin_matricula)
VALUES ('2027-1', '2027-03-15', '2027-07-16', '2026-11-16', '2027-03-12');

INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
SELECT pc.id_plan_curso, p.id_periodo, ev.codigo, ev.nombre, ev.peso, ev.semana, 1
FROM pc
CROSS JOIN periodo_academico p
CROSS JOIN (VALUES ('EP', 'Examen Parcial', 40, 8), ('EF', 'Examen Final', 60, 16)) AS ev(codigo, nombre, peso, semana)
WHERE pc.codigo IN ('ISI001', 'ISI002', 'ISI010')
  AND p.codigo = '2027-1';

INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo)
SELECT pc.id_plan_curso, p.id_periodo, d.id_docente, s.codigo, s.cupo
FROM (VALUES
    ('ISI001', 'ISI101-A', 1,  'DOC005'),
    ('ISI001', 'ISI101-B', 30, 'DOC006'),
    ('ISI002', 'ISI102-A', 30, 'DOC007'),
    ('ISI010', 'ISI110-A', 30, 'DOC008')
) AS s(curso, codigo, cupo, docente)
INNER JOIN pc ON pc.codigo = s.curso
INNER JOIN docente d ON d.codigo = s.docente
CROSS JOIN periodo_academico p
WHERE p.codigo = '2027-1';

INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin, aula)
SELECT sec.id_seccion, h.dia, h.inicio, h.fin, h.aula
FROM (VALUES
    ('ISI101-A', 1, TIME '08:00', TIME '10:00', 'Aula 101'),
    ('ISI101-A', 3, TIME '08:00', TIME '10:00', 'Aula 101'),
    ('ISI101-B', 2, TIME '14:00', TIME '16:00', 'Aula 102'),
    ('ISI101-B', 4, TIME '14:00', TIME '16:00', 'Aula 102'),
    ('ISI102-A', 1, TIME '09:00', TIME '11:00', 'Aula 103'),
    ('ISI102-A', 5, TIME '08:00', TIME '10:00', 'Aula 103'),
    ('ISI110-A', 2, TIME '10:00', TIME '12:00', 'Aula 204'),
    ('ISI110-A', 4, TIME '10:00', TIME '12:00', 'Aula 204')
) AS h(codigo, dia, inicio, fin, aula)
INNER JOIN seccion sec ON sec.codigo = h.codigo
INNER JOIN periodo_academico p ON p.id_periodo = sec.id_periodo AND p.codigo = '2027-1';

UPDATE seccion SET estado = 'ABIERTA'
WHERE id_periodo = (SELECT id_periodo FROM periodo_academico WHERE codigo = '2027-1');

COMMIT;

\echo '=== ESCENARIO DE PRUEBAS CARGADO ==='
