-- =========================================================
-- PRUEBAS DE LAS REGLAS ACADÉMICAS (migraciones 01 a 05)
--
-- Ejecutar sobre una BD con basededatosuniversidad.sql +
-- migracion_01 a migracion_05 + inserts.sql.
-- Todo corre en una transacción que se revierte al final.
-- Las pruebas de plazo de notas asumen que hoy está dentro del
-- periodo 2026-2 (la semana 16 es del 23/11/2026 al 29/11/2026).
-- =========================================================

\set ON_ERROR_STOP on

BEGIN;

CREATE FUNCTION pg_temp.esperar_error(p_sql TEXT, p_fragmento TEXT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
    EXECUTE p_sql;
    RAISE EXCEPTION 'FALLO: se esperaba el error "%" en: %', p_fragmento, p_sql;
EXCEPTION
    WHEN OTHERS THEN
        IF SQLERRM LIKE 'FALLO:%' THEN
            RAISE;
        END IF;

        IF position(p_fragmento IN SQLERRM) = 0 THEN
            RAISE EXCEPTION 'FALLO: error distinto en % -> %', p_sql, SQLERRM;
        END IF;

        RAISE NOTICE 'OK (error esperado): %', SQLERRM;
END;
$$;

CREATE FUNCTION pg_temp.verificar(p_condicion BOOLEAN, p_mensaje TEXT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_condicion IS NOT TRUE THEN
        RAISE EXCEPTION 'FALLO: %', p_mensaje;
    END IF;

    RAISE NOTICE 'OK: %', p_mensaje;
END;
$$;

-- Las evaluaciones solo se crean en periodos planificados: el periodo 2026-2
-- vuelve a PLANIFICADO para preparar los datos y luego pasa a EN_CURSO.
UPDATE periodo_academico SET estado = 'PLANIFICADO' WHERE id_periodo = 1;

-- Usuario solo docente (sin rol administrador) para las pruebas de plazo.
INSERT INTO usuario (id_docente, nombre_usuario, nombre_mostrar, password_hash)
VALUES (2, 'docente_prueba', 'Docente de prueba', repeat('x', 60));

INSERT INTO usuario_rol (id_usuario, id_rol)
SELECT u.id_usuario, r.id_rol
FROM usuario u, rol r
WHERE u.nombre_usuario = 'docente_prueba'
  AND r.codigo = 'DOCENTE';


-- 1. MALLA ---------------------------------------------------
SELECT pg_temp.esperar_error(
    'UPDATE plan_curso SET creditos = 0 WHERE id_plan_curso = 2',
    'ck_plan_curso_creditos');

SELECT pg_temp.esperar_error(
    'UPDATE plan_curso SET horas_semanales = NULL WHERE id_plan_curso = 2',
    'horas_semanales');

SELECT pg_temp.esperar_error(
    'INSERT INTO plan_curso_prerrequisito VALUES (1, 1)',
    'ck_prerrequisito_distinto');

INSERT INTO plan_curso_prerrequisito VALUES (4, 1);

SELECT pg_temp.esperar_error(
    'INSERT INTO plan_curso_prerrequisito VALUES (1, 4)',
    'ciclo');


-- 2. ESQUEMA DE EVALUACIONES ---------------------------------
SELECT pg_temp.verificar(
    (SELECT COUNT(*) FROM evaluacion WHERE id_seccion = 1) = 4,
    'La sección 1 recibió las 4 evaluaciones del esquema');

SELECT pg_temp.esperar_error(
    $q$INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
       VALUES (1, 1, 'EX', 'Extra', 10, 10, 1)$q$,
    'no puede superar 100%');

SELECT pg_temp.esperar_error(
    $q$INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
       VALUES (2, 1, 'EX', 'Extra', 10, 19, 1)$q$,
    'ck_evaluacion_curso_semana');

-- Nueva sección del mismo curso y periodo: recibe el esquema.
INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo)
VALUES (1, 1, 3, 'ISI101-B', 30);

SELECT pg_temp.verificar(
    (SELECT COUNT(*) FROM evaluacion e
     INNER JOIN seccion s ON s.id_seccion = e.id_seccion
     WHERE s.codigo = 'ISI101-B') = 4,
    'La sección nueva ISI101-B recibió el esquema automáticamente');

-- Fecha: semana 1 = semana del 15/08/2026 (lunes 10/08).
-- Semana 3, sesión 2 (miércoles) = 26/08/2026.
SELECT pg_temp.verificar(
    fn_fecha_evaluacion(1, 3, 2) = DATE '2026-08-26',
    'Semana 3, sesión 2 cae el miércoles 26/08/2026');

SELECT pg_temp.verificar(
    (SELECT fecha_efectiva FROM v_evaluacion_seccion
     WHERE id_seccion = 1 AND codigo = 'EF') = DATE '2026-11-23',
    'EF (semana 16, sesión 1) es el lunes 23/11/2026');

-- Clonar al periodo siguiente
INSERT INTO periodo_academico (codigo, fecha_inicio, fecha_fin, inicio_matricula, fin_matricula)
VALUES ('2027-1', '2027-03-15', '2027-07-15', '2027-02-15', '2027-03-14');

SELECT pg_temp.verificar(
    fn_clonar_esquema_evaluacion(1, 1, (SELECT id_periodo FROM periodo_academico WHERE codigo = '2027-1')) = 4,
    'Se clonaron 4 evaluaciones al periodo 2027-1');

SELECT pg_temp.esperar_error(
    'SELECT fn_clonar_esquema_evaluacion(1, 1, (SELECT id_periodo FROM periodo_academico WHERE codigo = ''2027-1''))',
    'ya tiene evaluaciones');


-- 3. HORARIOS INMUTABLES -------------------------------------
SELECT pg_temp.esperar_error(
    'UPDATE seccion_horario SET aula = ''Aula 999'' WHERE id_seccion = 1',
    'no se puede modificar');

SELECT pg_temp.esperar_error(
    'DELETE FROM seccion_horario WHERE id_seccion = 1',
    'no se puede modificar');

SELECT pg_temp.esperar_error(
    $q$INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin) VALUES (1, 5, '08:00', '10:00')$q$,
    'BORRADOR');


-- 4. MATRÍCULA: CRUCE, CUPO Y PRERREQUISITOS -----------------
-- Sección de otro curso con horario que choca (lunes 09:00-11:00).
INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
VALUES (2, 1, 'EF', 'Examen Final', 100, 16, 1),
       (3, 1, 'EF', 'Examen Final', 100, 16, 1),
       (4, 1, 'EF', 'Examen Final', 100, 16, 1);

INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo)
VALUES (2, 1, 2, 'ISI102-A', 30),
       (3, 1, 2, 'ISI103-A', 1),
       (4, 1, 2, 'ISI104-A', 30);

INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin)
SELECT s.id_seccion, h.dia, h.inicio, h.fin
FROM seccion s
INNER JOIN (VALUES
    ('ISI102-A', 1, TIME '09:00', TIME '11:00'),
    ('ISI102-A', 3, TIME '14:00', TIME '16:00'),
    ('ISI103-A', 2, TIME '08:00', TIME '10:00'),
    ('ISI103-A', 4, TIME '08:00', TIME '10:00'),
    ('ISI104-A', 5, TIME '08:00', TIME '10:00'),
    ('ISI104-A', 5, TIME '10:00', TIME '12:00')
) AS h(codigo, dia, inicio, fin)
    ON h.codigo = s.codigo;

UPDATE seccion SET estado = 'ABIERTA' WHERE codigo IN ('ISI102-A', 'ISI103-A', 'ISI104-A');

SELECT pg_temp.esperar_error(
    'INSERT INTO detalle_matricula (id_matricula, id_seccion) SELECT 1, id_seccion FROM seccion WHERE codigo = ''ISI102-A''',
    'Cruce de horario');

INSERT INTO detalle_matricula (id_matricula, id_seccion)
SELECT 1, id_seccion FROM seccion WHERE codigo = 'ISI103-A';

SELECT pg_temp.esperar_error(
    'INSERT INTO detalle_matricula (id_matricula, id_seccion) SELECT 2, id_seccion FROM seccion WHERE codigo = ''ISI103-A''',
    'no tiene cupos');

SELECT pg_temp.esperar_error(
    'INSERT INTO detalle_matricula (id_matricula, id_seccion) SELECT 1, id_seccion FROM seccion WHERE codigo = ''ISI104-A''',
    'Falta aprobar el prerrequisito');

SELECT pg_temp.esperar_error(
    'INSERT INTO detalle_matricula (id_matricula, id_seccion) SELECT 1, id_seccion FROM seccion WHERE codigo = ''ISI101-B''',
    'no está abierta');


-- 5. RETIRO CONSERVA EL COBRO --------------------------------
INSERT INTO tarifa_periodo (id_periodo, costo_matricula, costo_credito_mensual, cantidad_mensualidades)
VALUES (1, 300, 50, 5);

UPDATE detalle_matricula
SET estado = 'RETIRADO'
WHERE id_matricula = 1
  AND id_seccion = (SELECT id_seccion FROM seccion WHERE codigo = 'ISI103-A');

SELECT pg_temp.verificar(
    (SELECT fecha_retiro FROM detalle_matricula
     WHERE id_matricula = 1 AND estado = 'RETIRADO') = CURRENT_DATE,
    'El retiro registra la fecha automáticamente');

SELECT pg_temp.verificar(
    (SELECT total_creditos FROM v_costo_matricula WHERE id_matricula = 1) = 8,
    'El curso retirado sigue sumando créditos en el costo (4 + 4)');

SELECT pg_temp.verificar(
    (SELECT resultado FROM v_resultado_curso r
     INNER JOIN detalle_matricula dm ON dm.id_detalle = r.id_detalle
     WHERE dm.id_matricula = 1 AND dm.estado = 'RETIRADO') = 'RETIRADO',
    'El resultado del curso retirado es RETIRADO');


-- Datos listos: el periodo pasa a EN_CURSO
UPDATE periodo_academico SET estado = 'EN_CURSO' WHERE id_periodo = 1;

SELECT pg_temp.esperar_error(
    $q$INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
       VALUES (5, 1, 'EF', 'Examen Final', 100, 16, 1)$q$,
    'periodos planificados');

SELECT pg_temp.esperar_error(
    $q$UPDATE evaluacion_curso SET semana = 15 WHERE id_plan_curso = 1 AND id_periodo = 1 AND codigo = 'EF'$q$,
    'periodos planificados');

SELECT pg_temp.esperar_error(
    $q$DELETE FROM evaluacion_curso WHERE id_plan_curso = 1 AND id_periodo = 1 AND codigo = 'PC2'$q$,
    'periodos planificados');

-- 6. LOS PAGOS NO BLOQUEAN LA ASISTENCIA ---------------------
UPDATE matricula SET estado = 'REGISTRADA' WHERE id_matricula = 2;

SELECT fn_abrir_asistencia(
    1,
    (SELECT id_horario FROM seccion_horario WHERE id_seccion = 1 AND dia_semana = 1),
    DATE '2026-11-23',
    'Repaso',
    1) AS id_sesion_prueba \gset

SELECT pg_temp.verificar(
    (SELECT COUNT(*) FROM asistencia WHERE id_sesion = :id_sesion_prueba) = 2,
    'La matrícula REGISTRADA (sin pago confirmado) aparece en la asistencia');


-- 7. PLAZO DE NOTAS Y AUDITORÍA ------------------------------
-- PC1 (31/08) ya venció; EF (23/11) está en plazo.
SELECT pg_temp.esperar_error(
    $q$INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por)
       SELECT 2, id_evaluacion, 15, (SELECT id_usuario FROM usuario WHERE nombre_usuario = 'docente_prueba')
       FROM v_evaluacion_seccion WHERE id_seccion = 1 AND codigo = 'PC1'$q$,
    'venció');

SELECT pg_temp.esperar_error(
    $q$INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por)
       SELECT 2, id_evaluacion, 15, 1
       FROM v_evaluacion_seccion WHERE id_seccion = 1 AND codigo = 'PC1'$q$,
    'venció');

INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por, motivo_cambio)
SELECT 2, id_evaluacion,
       CASE codigo WHEN 'PC1' THEN 13.40 WHEN 'EP' THEN 13.60 ELSE 13.40 END,
       1, 'Regularización de notas'
FROM v_evaluacion_seccion
WHERE id_seccion = 1 AND codigo IN ('PC1', 'EP', 'PC2');

INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por)
SELECT 2, id_evaluacion, 13.60, (SELECT id_usuario FROM usuario WHERE nombre_usuario = 'docente_prueba')
FROM v_evaluacion_seccion
WHERE id_seccion = 1 AND codigo = 'EF';

SELECT pg_temp.verificar(
    (SELECT COUNT(*) FROM calificacion_auditoria a
     INNER JOIN calificacion c ON c.id_calificacion = a.id_calificacion
     WHERE c.id_detalle = 2 AND a.fuera_de_plazo AND a.motivo IS NOT NULL AND a.id_usuario = 1) = 3,
    'Las 3 notas fuera de plazo del admin quedaron auditadas con motivo y usuario');

SELECT pg_temp.verificar(
    (SELECT COUNT(*) FROM calificacion_auditoria a
     INNER JOIN calificacion c ON c.id_calificacion = a.id_calificacion
     WHERE c.id_detalle = 2 AND NOT a.fuera_de_plazo) = 1,
    'La nota en plazo del docente quedó auditada');

-- Guardar la misma nota fuera de plazo no falla (no hay cambio).
UPDATE calificacion
SET registrado_por = (SELECT id_usuario FROM usuario WHERE nombre_usuario = 'docente_prueba')
WHERE id_detalle = 2;

-- 8. PROMEDIO SIN REDONDEAR PARCIALES ------------------------
-- 0.2*13.4 + 0.3*13.6 + 0.2*13.4 + 0.3*13.6 = 13.52 -> 14
SELECT pg_temp.verificar(
    (SELECT promedio_ponderado = 13.52 AND nota_final = 14 AND resultado = 'APROBADO'
     FROM v_resultado_curso WHERE id_detalle = 2),
    'Promedio 13.52 sin redondear parciales; nota final 14');

SELECT pg_temp.verificar(
    ROUND(13.5::NUMERIC, 0) = 14,
    '13.5 redondea a 14');


-- 9. CAMBIO DE DOCENTE ---------------------------------------
UPDATE seccion SET id_docente = 4 WHERE id_seccion = 1;

SELECT pg_temp.verificar(
    (SELECT id_docente FROM seccion WHERE id_seccion = 1) = 4,
    'Se puede cambiar el docente de una sección abierta');

UPDATE docente SET activo = FALSE WHERE id_docente = 5;

SELECT pg_temp.esperar_error(
    'UPDATE seccion SET id_docente = 5 WHERE id_seccion = 1',
    'no está activo');


-- 10. USUARIOS -----------------------------------------------
INSERT INTO usuario (nombre_usuario, nombre_mostrar, password_hash)
VALUES ('secretaria', 'Secretaría académica', repeat('x', 60));

SELECT pg_temp.esperar_error(
    $q$INSERT INTO usuario_rol (id_usuario, id_rol)
       SELECT u.id_usuario, r.id_rol FROM usuario u, rol r
       WHERE u.nombre_usuario = 'secretaria' AND r.codigo = 'DOCENTE'$q$,
    'rol DOCENTE');

-- 11. SOLICITUDES DE REPROGRAMACIÓN ---------------------------
-- (asumen que hoy está dentro del periodo y antes del 15/12/2026)
-- La sección 1 quedó con el docente 4 (prueba 9): vuelve al docente 1 (usuario 1)
UPDATE seccion SET id_docente = 1 WHERE id_seccion = 1;

-- EF ya tiene notas: no se puede reprogramar
SELECT pg_temp.esperar_error(
    $q$INSERT INTO solicitud_reprogramacion (tipo, id_evaluacion, fecha_original, fecha_nueva, motivo, solicitado_por)
       SELECT 'EVALUACION', id_evaluacion, CURRENT_DATE, CURRENT_DATE + 3, 'Feriado', 1
       FROM v_evaluacion_seccion WHERE id_seccion = 1 AND codigo = 'EF'$q$,
    'ya tiene notas');

-- Evaluación nueva sin notas (se agrega con el periodo planificado)
UPDATE periodo_academico SET estado = 'PLANIFICADO' WHERE id_periodo = 1;
UPDATE evaluacion_curso SET peso_porcentaje = 20 WHERE id_plan_curso = 1 AND id_periodo = 1 AND codigo = 'EF';
INSERT INTO evaluacion_curso (id_plan_curso, id_periodo, codigo, nombre, peso_porcentaje, semana, sesion)
VALUES (1, 1, 'TA', 'Tarea académica', 10, 17, 1);
UPDATE periodo_academico SET estado = 'EN_CURSO' WHERE id_periodo = 1;

-- Un docente que no es de la sección no puede solicitar
SELECT pg_temp.esperar_error(
    $q$INSERT INTO solicitud_reprogramacion (tipo, id_evaluacion, fecha_original, fecha_nueva, motivo, solicitado_por)
       SELECT 'EVALUACION', id_evaluacion, CURRENT_DATE, CURRENT_DATE + 3, 'Feriado',
              (SELECT id_usuario FROM usuario WHERE nombre_usuario = 'docente_prueba')
       FROM v_evaluacion_seccion WHERE id_seccion = 1 AND codigo = 'TA'$q$,
    'Solo el docente');

INSERT INTO solicitud_reprogramacion (tipo, id_evaluacion, fecha_original, fecha_nueva, motivo, solicitado_por)
SELECT 'EVALUACION', id_evaluacion, DATE '2000-01-01', CURRENT_DATE + 3, 'Feriado nacional', 1
FROM v_evaluacion_seccion WHERE id_seccion = 1 AND codigo = 'TA';

SELECT pg_temp.verificar(
    (SELECT estado = 'PENDIENTE' AND fecha_original <> DATE '2000-01-01'
     FROM solicitud_reprogramacion WHERE tipo = 'EVALUACION'),
    'La solicitud queda PENDIENTE y la fecha original la pone la BD');

SELECT pg_temp.esperar_error(
    $q$INSERT INTO solicitud_reprogramacion (tipo, id_evaluacion, fecha_original, fecha_nueva, motivo, solicitado_por)
       SELECT 'EVALUACION', id_evaluacion, CURRENT_DATE, CURRENT_DATE + 4, 'Otra vez', 1
       FROM v_evaluacion_seccion WHERE id_seccion = 1 AND codigo = 'TA'$q$,
    'pendiente');

SELECT pg_temp.verificar(
    (SELECT fecha_reprogramada IS NULL FROM v_evaluacion_seccion WHERE id_seccion = 1 AND codigo = 'TA'),
    'Una solicitud pendiente no cambia la fecha');

-- Un docente no puede aprobar; rechazar exige comentario
SELECT pg_temp.esperar_error(
    $q$UPDATE solicitud_reprogramacion SET estado = 'APROBADA',
         resuelto_por = (SELECT id_usuario FROM usuario WHERE nombre_usuario = 'docente_prueba')
       WHERE tipo = 'EVALUACION'$q$,
    'Solo un administrador');

SELECT pg_temp.esperar_error(
    $q$UPDATE solicitud_reprogramacion SET estado = 'RECHAZADA', resuelto_por = 1 WHERE tipo = 'EVALUACION'$q$,
    'ck_solicitud_resolucion');

UPDATE solicitud_reprogramacion SET estado = 'APROBADA', resuelto_por = 1 WHERE tipo = 'EVALUACION';

SELECT pg_temp.verificar(
    (SELECT fecha_efectiva = CURRENT_DATE + 3 FROM v_evaluacion_seccion WHERE id_seccion = 1 AND codigo = 'TA'),
    'Al aprobar, la evaluación toma la nueva fecha');

SELECT pg_temp.esperar_error(
    $q$UPDATE solicitud_reprogramacion SET estado = 'RECHAZADA', resuelto_por = 1, comentario_resolucion = 'x'
       WHERE tipo = 'EVALUACION'$q$,
    'ya fue resuelta');

-- Clase: mover el próximo lunes al sábado siguiente, de 09:00 a 11:00
INSERT INTO solicitud_reprogramacion (tipo, id_horario, fecha_original, fecha_nueva, hora_inicio_nueva, hora_fin_nueva, motivo, solicitado_por)
SELECT 'CLASE', sh.id_horario,
       CURRENT_DATE + ((8 - EXTRACT(ISODOW FROM CURRENT_DATE)::INT) % 7),
       CURRENT_DATE + ((8 - EXTRACT(ISODOW FROM CURRENT_DATE)::INT) % 7) + 5,
       TIME '09:00', TIME '11:00', 'Congreso académico', 1
FROM seccion_horario sh WHERE sh.id_seccion = 1 AND sh.dia_semana = 1;

SELECT pg_temp.esperar_error(
    $q$INSERT INTO solicitud_reprogramacion (tipo, id_horario, fecha_original, fecha_nueva, hora_inicio_nueva, hora_fin_nueva, motivo, solicitado_por)
       SELECT 'CLASE', sh.id_horario, CURRENT_DATE + ((9 - EXTRACT(ISODOW FROM CURRENT_DATE)::INT) % 7),
              CURRENT_DATE + 6, TIME '09:00', TIME '11:00', 'Día equivocado', 1
       FROM seccion_horario sh WHERE sh.id_seccion = 1 AND sh.dia_semana = 1$q$,
    'no corresponde al día');

UPDATE solicitud_reprogramacion SET estado = 'APROBADA', resuelto_por = 1, comentario_resolucion = 'Aprobado'
WHERE tipo = 'CLASE';

SELECT pg_temp.esperar_error(
    $q$SELECT fn_abrir_asistencia(1, (SELECT id_horario FROM seccion_horario WHERE id_seccion = 1 AND dia_semana = 1),
       CURRENT_DATE + ((8 - EXTRACT(ISODOW FROM CURRENT_DATE)::INT) % 7), 'Clase movida', 1)$q$,
    'fue reprogramada');

SELECT fn_abrir_asistencia(
    1,
    (SELECT id_horario FROM seccion_horario WHERE id_seccion = 1 AND dia_semana = 1),
    CURRENT_DATE + ((8 - EXTRACT(ISODOW FROM CURRENT_DATE)::INT) % 7) + 5,
    'Clase reprogramada',
    1) AS id_sesion_reprogramada \gset

SELECT pg_temp.verificar(
    (SELECT COUNT(*) FROM asistencia WHERE id_sesion = :id_sesion_reprogramada) = 2,
    'La clase reprogramada abre asistencia en la nueva fecha');

SELECT pg_temp.verificar(
    (SELECT COUNT(*) FROM v_solicitud_reprogramacion WHERE codigo_seccion = 'ISI101-A') = 2,
    'La vista de solicitudes resuelve la sección de evaluaciones y clases');


-- 12. MIGRACIÓN 03: PRERREQUISITOS DE PERIODOS ANTERIORES Y ESTADOS
-- ISI004 exige ISI001 (prueba 1). EST001 aprueba ISI001 en 2026-2
-- (corrección del administrador con motivo).
INSERT INTO calificacion (id_detalle, id_evaluacion, nota, registrado_por, motivo_cambio)
SELECT 1, e.id_evaluacion, 18, 1, 'Prueba migración 03'
FROM evaluacion e
WHERE e.id_seccion = 1
ON CONFLICT (id_detalle, id_evaluacion)
DO UPDATE SET nota = EXCLUDED.nota, registrado_por = EXCLUDED.registrado_por, motivo_cambio = EXCLUDED.motivo_cambio;

SELECT pg_temp.verificar(
    (SELECT resultado FROM v_resultado_curso WHERE id_detalle = 1) = 'APROBADO',
    'EST001 aprobó ISI001 en 2026-2');

-- Un periodo anterior (2026-1) y uno posterior (2027-1, creado en la prueba 2),
-- cada uno con una sección abierta de ISI004.
INSERT INTO periodo_academico (codigo, fecha_inicio, fecha_fin, inicio_matricula, fin_matricula)
VALUES ('2026-1', '2026-03-15', '2026-07-15', '2026-02-15', '2026-03-14');

SELECT fn_clonar_esquema_evaluacion(4, 1, id_periodo) FROM periodo_academico WHERE codigo IN ('2026-1', '2027-1');

INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo)
SELECT 4, id_periodo, 2, 'ISI104-' || codigo, 30
FROM periodo_academico
WHERE codigo IN ('2026-1', '2027-1');

INSERT INTO seccion_horario (id_seccion, dia_semana, hora_inicio, hora_fin)
SELECT s.id_seccion, d.dia, TIME '16:00', TIME '18:00'
FROM seccion s, (VALUES (2), (4)) AS d(dia)
WHERE s.codigo IN ('ISI104-2026-1', 'ISI104-2027-1');

UPDATE seccion SET estado = 'ABIERTA' WHERE codigo IN ('ISI104-2026-1', 'ISI104-2027-1');

INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, registrado_por)
SELECT m.id_estudiante_plan, p.id_periodo, p.inicio_matricula, 1
FROM matricula m, periodo_academico p
WHERE m.id_matricula = 1
  AND p.codigo IN ('2026-1', '2027-1');

-- 2027-1 empieza después de 2026-2: el prerrequisito ya está aprobado.
INSERT INTO detalle_matricula (id_matricula, id_seccion)
SELECT m.id_matricula, s.id_seccion
FROM matricula m
INNER JOIN periodo_academico p ON p.id_periodo = m.id_periodo
INNER JOIN seccion s ON s.id_periodo = p.id_periodo AND s.codigo = 'ISI104-2027-1'
WHERE p.codigo = '2027-1'
  AND m.id_estudiante_plan = (SELECT id_estudiante_plan FROM matricula WHERE id_matricula = 1);

SELECT pg_temp.verificar(
    EXISTS (SELECT 1 FROM detalle_matricula dm
            INNER JOIN seccion s ON s.id_seccion = dm.id_seccion
            WHERE s.codigo = 'ISI104-2027-1' AND dm.estado = 'INSCRITO'),
    'Con el prerrequisito aprobado en un periodo anterior, la inscripción procede');

-- 2026-1 empieza antes de 2026-2: esa aprobación todavía no existía.
SELECT pg_temp.esperar_error(
    $q$INSERT INTO detalle_matricula (id_matricula, id_seccion)
       SELECT m.id_matricula, s.id_seccion
       FROM matricula m
       INNER JOIN periodo_academico p ON p.id_periodo = m.id_periodo
       INNER JOIN seccion s ON s.id_periodo = p.id_periodo AND s.codigo = 'ISI104-2026-1'
       WHERE p.codigo = '2026-1'
         AND m.id_estudiante_plan = (SELECT id_estudiante_plan FROM matricula WHERE id_matricula = 1)$q$,
    'Falta aprobar el prerrequisito');

-- Estados redundantes eliminados
SELECT pg_temp.esperar_error(
    $q$UPDATE periodo_academico SET estado = 'MATRICULA' WHERE codigo = '2027-1'$q$,
    'ck_periodo_estado');

SELECT pg_temp.esperar_error(
    $q$UPDATE matricula SET estado = 'CERRADA' WHERE id_matricula = 1$q$,
    'ck_matricula_estado');


-- 13. MIGRACIÓN 04: VENTANA DE MATRÍCULA Y CIERRE DEL PERIODO
-- 2027-1: matrícula del 15/02/2027 al 14/03/2027
SELECT pg_temp.esperar_error(
    $q$INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, registrado_por)
       SELECT m.id_estudiante_plan, p.id_periodo, DATE '2027-04-01', 1
       FROM matricula m, periodo_academico p
       WHERE m.id_matricula = 2 AND p.codigo = '2027-1'$q$,
    'La matrícula del periodo 2027-1 es del 15/02/2027 al 14/03/2027');

-- Reactivar una matrícula anulada fuera de la ventana de 2026-2
UPDATE matricula SET estado = 'ANULADA' WHERE id_matricula = 2;

SELECT pg_temp.esperar_error(
    $q$UPDATE matricula SET estado = 'REGISTRADA', fecha_matricula = DATE '2026-09-01' WHERE id_matricula = 2$q$,
    'La matrícula del periodo 2026-2 es del');

-- Cerrar 2027-1: la sección abierta pasa a CERRADA y el borrador a CANCELADA
INSERT INTO seccion (id_plan_curso, id_periodo, id_docente, codigo, cupo)
SELECT 5, id_periodo, 2, 'ISI105-2027-1', 30 FROM periodo_academico WHERE codigo = '2027-1';

UPDATE periodo_academico SET estado = 'CERRADO' WHERE codigo = '2027-1';

SELECT pg_temp.verificar(
    (SELECT estado FROM seccion WHERE codigo = 'ISI104-2027-1') = 'CERRADA'
    AND (SELECT estado FROM seccion WHERE codigo = 'ISI105-2027-1') = 'CANCELADA',
    'Al cerrar el periodo, la sección abierta queda CERRADA y el borrador CANCELADA');

SELECT pg_temp.esperar_error(
    $q$UPDATE periodo_academico SET estado = 'EN_CURSO' WHERE codigo = '2027-1'$q$,
    'no se puede reabrir');

SELECT pg_temp.esperar_error(
    $q$INSERT INTO matricula (id_estudiante_plan, id_periodo, fecha_matricula, registrado_por)
       SELECT m.id_estudiante_plan, p.id_periodo, p.inicio_matricula, 1
       FROM matricula m, periodo_academico p
       WHERE m.id_matricula = 2 AND p.codigo = '2027-1'$q$,
    'ya está cerrado');


-- 14. MIGRACIÓN 05: USUARIOS
SELECT pg_temp.verificar(
    NOT EXISTS (SELECT 1 FROM rol WHERE codigo = 'ACADEMICO')
    AND (SELECT COUNT(*) FROM rol) = 2,
    'Solo existen los roles ADMINISTRADOR y DOCENTE');

SELECT pg_temp.esperar_error(
    $q$INSERT INTO usuario (nombre_usuario, nombre_mostrar, password_hash)
       VALUES ('JPerez', 'Juan Pérez', repeat('x', 60))$q$,
    'ck_usuario_nombre_minusculas');

SELECT pg_temp.esperar_error(
    $q$INSERT INTO usuario (nombre_usuario, nombre_mostrar, password_hash)
       VALUES ('jp', 'Juan Pérez', repeat('x', 60))$q$,
    'ck_usuario_nombre_minusculas');

\echo '=== TODAS LAS PRUEBAS PASARON ==='

ROLLBACK;
