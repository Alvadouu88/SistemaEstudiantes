-- =========================================================
-- ESQUEMA DE LA BASE DE DATOS (Khipu · gestión y seguimiento académico)
--
-- Crea todas las tablas, restricciones, vistas, funciones y triggers (reglas de negocio:
-- prerrequisitos, cupo, cruces de horario, ventanas de matrícula, plazos de notas,
-- cierre de periodos, reprogramaciones, etc.). No contiene datos.
--
-- Uso (BD vacía en UTF-8):
--   createdb -E UTF8 -T template0 GestorEstudiantes
--   psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f basededatosuniversidad.sql
--   psql -d GestorEstudiantes -v ON_ERROR_STOP=1 -f datos_completos.sql
--
-- Consolida el esquema original y sus migraciones 01-05 (reglas académicas, solicitudes de
-- reprogramación, coherencia de la matrícula, cierre de periodo y ventana de matrícula, usuarios).
-- Los cambios de esquema se hacen en este archivo (ver LEEME.md).
-- =========================================================

\set ON_ERROR_STOP on

BEGIN;

--
-- PostgreSQL database dump
--


-- Dumped from database version 18.3
-- Dumped by pg_dump version 18.3

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: fn_abrir_asistencia(bigint, bigint, date, character varying, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_abrir_asistencia(p_id_seccion bigint, p_id_horario bigint, p_fecha date, p_tema character varying, p_id_usuario bigint) RETURNS bigint
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id_sesion BIGINT;
    v_id_docente BIGINT;
    v_dia_semana SMALLINT;
    v_fecha_inicio DATE;
    v_fecha_fin DATE;
    v_estado_periodo VARCHAR(20);
    v_fecha_movida DATE;
BEGIN
    SELECT u.id_docente
    INTO v_id_docente
    FROM usuario u
    INNER JOIN docente d
        ON d.id_docente = u.id_docente
    WHERE u.id_usuario = p_id_usuario
      AND u.activo = TRUE
      AND d.activo = TRUE;

    IF NOT FOUND OR v_id_docente IS NULL THEN
        RAISE EXCEPTION 'El usuario no pertenece a un docente activo.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM seccion s
        WHERE s.id_seccion = p_id_seccion
          AND s.id_docente = v_id_docente
          AND s.estado = 'ABIERTA'
    ) THEN
        RAISE EXCEPTION 'La sección no está abierta o no pertenece al docente.';
    END IF;

    SELECT p.fecha_inicio, p.fecha_fin, p.estado
    INTO v_fecha_inicio, v_fecha_fin, v_estado_periodo
    FROM seccion s
    INNER JOIN periodo_academico p
        ON p.id_periodo = s.id_periodo
    WHERE s.id_seccion = p_id_seccion;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No se encontró el periodo académico de la sección.';
    END IF;

    IF v_estado_periodo <> 'EN_CURSO' THEN
        RAISE EXCEPTION 'El periodo académico no está en curso.';
    END IF;

    IF p_fecha IS NULL
       OR p_fecha < v_fecha_inicio
       OR p_fecha > v_fecha_fin THEN
        RAISE EXCEPTION 'La fecha de la sesión está fuera del periodo académico.';
    END IF;

    SELECT sh.dia_semana
    INTO v_dia_semana
    FROM seccion_horario sh
    WHERE sh.id_horario = p_id_horario
      AND sh.id_seccion = p_id_seccion;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El horario no pertenece a la sección.';
    END IF;

    -- Una clase reprogramada hacia esta fecha se dicta aunque no sea su día habitual
    IF NOT EXISTS (
        SELECT 1 FROM solicitud_reprogramacion
        WHERE tipo = 'CLASE' AND estado = 'APROBADA'
          AND id_horario = p_id_horario AND fecha_nueva = p_fecha
    ) THEN
        IF EXTRACT(ISODOW FROM p_fecha) <> v_dia_semana THEN
            RAISE EXCEPTION 'La fecha seleccionada no corresponde al día del horario.';
        END IF;

        SELECT fecha_nueva INTO v_fecha_movida
        FROM solicitud_reprogramacion
        WHERE tipo = 'CLASE' AND estado = 'APROBADA'
          AND id_horario = p_id_horario AND fecha_original = p_fecha;

        IF FOUND THEN
            RAISE EXCEPTION 'La clase de esta fecha fue reprogramada al %.', to_char(v_fecha_movida, 'DD/MM/YYYY');
        END IF;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM sesion_clase sc
        WHERE sc.id_seccion = p_id_seccion
          AND sc.id_horario = p_id_horario
          AND sc.fecha = p_fecha
    ) THEN
        RAISE EXCEPTION 'Ya existe una sesión para esta sección, horario y fecha.';
    END IF;

    INSERT INTO sesion_clase (id_seccion, id_horario, fecha, tema, abierta_por)
    VALUES (p_id_seccion, p_id_horario, p_fecha, p_tema, p_id_usuario)
    RETURNING id_sesion
    INTO v_id_sesion;

    -- Inscritos como presentes; los pagos no bloquean (solo se excluyen matrículas anuladas)
    INSERT INTO asistencia (id_sesion, id_detalle, asistio)
    SELECT v_id_sesion, dm.id_detalle, TRUE
    FROM detalle_matricula dm
    INNER JOIN matricula m
        ON m.id_matricula = dm.id_matricula
    WHERE dm.id_seccion = p_id_seccion
      AND dm.estado = 'INSCRITO'
      AND m.estado <> 'ANULADA'
      AND m.id_periodo = (
          SELECT s.id_periodo
          FROM seccion s
          WHERE s.id_seccion = p_id_seccion
      );

    RETURN v_id_sesion;
END;
$$;


--
-- Name: fn_asignar_evaluaciones_seccion(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_asignar_evaluaciones_seccion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO evaluacion (id_seccion, id_evaluacion_curso)
    SELECT NEW.id_seccion, ec.id_evaluacion_curso
    FROM evaluacion_curso ec
    WHERE ec.id_plan_curso = NEW.id_plan_curso
      AND ec.id_periodo = NEW.id_periodo
    ON CONFLICT ON CONSTRAINT uq_evaluacion DO NOTHING;

    RETURN NEW;
END;
$$;


--
-- Name: fn_auditar_calificacion(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_auditar_calificacion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_fecha DATE;
BEGIN
    IF TG_OP = 'UPDATE'
       AND NEW.nota = OLD.nota THEN
        RETURN NEW;
    END IF;

    SELECT fecha_efectiva
    INTO v_fecha
    FROM v_evaluacion_seccion
    WHERE id_evaluacion = NEW.id_evaluacion;

    INSERT INTO calificacion_auditoria (
        id_calificacion,
        nota_anterior,
        nota_nueva,
        id_usuario,
        motivo,
        fuera_de_plazo
    )
    VALUES (
        NEW.id_calificacion,
        CASE WHEN TG_OP = 'UPDATE' THEN OLD.nota END,
        NEW.nota,
        NEW.registrado_por,
        NEW.motivo_cambio,
        NOT (CURRENT_DATE BETWEEN v_fecha AND v_fecha + 7)
    );

    RETURN NEW;
END;
$$;


--
-- Name: fn_cerrar_asistencia(bigint, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_cerrar_asistencia(p_id_sesion bigint, p_id_usuario bigint) RETURNS TABLE(presentes integer, ausentes integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id_docente BIGINT;
BEGIN
    SELECT id_docente
    INTO v_id_docente
    FROM usuario
    WHERE id_usuario = p_id_usuario
      AND activo = TRUE;

    IF NOT EXISTS (
        SELECT 1
        FROM sesion_clase sc

        INNER JOIN seccion s
            ON s.id_seccion = sc.id_seccion

        WHERE sc.id_sesion = p_id_sesion
          AND sc.estado = 'ABIERTA'
          AND s.id_docente = v_id_docente
    ) THEN
        RAISE EXCEPTION
            'La sesión está cerrada o no pertenece al docente.';
    END IF;

    UPDATE sesion_clase
    SET
        estado = 'CERRADA',
        cerrada_por = p_id_usuario,
        cerrada_en = CURRENT_TIMESTAMP
    WHERE id_sesion = p_id_sesion;

    RETURN QUERY
    SELECT
        COUNT(*) FILTER (
            WHERE a.asistio = TRUE
        )::INTEGER,

        COUNT(*) FILTER (
            WHERE a.asistio = FALSE
        )::INTEGER

    FROM asistencia a
    WHERE a.id_sesion = p_id_sesion;
END;
$$;


--
-- Name: fn_cerrar_periodo(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_cerrar_periodo() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.estado = 'CERRADO' AND NEW.estado <> 'CERRADO' THEN
        RAISE EXCEPTION
            'El periodo % está cerrado y no se puede reabrir.',
            OLD.codigo;
    END IF;

    IF NEW.estado = 'CERRADO' AND OLD.estado <> 'CERRADO' THEN
        UPDATE seccion
        SET estado = CASE estado WHEN 'BORRADOR' THEN 'CANCELADA' ELSE 'CERRADA' END
        WHERE id_periodo = NEW.id_periodo
          AND estado IN ('ABIERTA', 'BORRADOR');
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_clonar_esquema_evaluacion(bigint, bigint, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_clonar_esquema_evaluacion(p_id_plan_curso bigint, p_periodo_origen bigint, p_periodo_destino bigint) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_total INTEGER;
BEGIN
    IF p_periodo_origen = p_periodo_destino THEN
        RAISE EXCEPTION
            'El periodo de origen y el de destino deben ser distintos.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM evaluacion_curso
        WHERE id_plan_curso = p_id_plan_curso
          AND id_periodo = p_periodo_origen
    ) THEN
        RAISE EXCEPTION
            'El periodo de origen no tiene evaluaciones para este curso.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM evaluacion_curso
        WHERE id_plan_curso = p_id_plan_curso
          AND id_periodo = p_periodo_destino
    ) THEN
        RAISE EXCEPTION
            'El periodo de destino ya tiene evaluaciones para este curso.';
    END IF;

    INSERT INTO evaluacion_curso (
        id_plan_curso,
        id_periodo,
        codigo,
        nombre,
        peso_porcentaje,
        semana,
        sesion
    )
    SELECT
        id_plan_curso,
        p_periodo_destino,
        codigo,
        nombre,
        peso_porcentaje,
        semana,
        sesion
    FROM evaluacion_curso
    WHERE id_plan_curso = p_id_plan_curso
      AND id_periodo = p_periodo_origen
    ORDER BY id_evaluacion_curso;

    GET DIAGNOSTICS v_total = ROW_COUNT;

    RETURN v_total;
END;
$$;


--
-- Name: fn_clonar_esquema_plan(bigint, bigint, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_clonar_esquema_plan(p_id_plan bigint, p_periodo_origen bigint, p_periodo_destino bigint) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_plan_curso BIGINT;
    v_total INTEGER := 0;
BEGIN
    FOR v_plan_curso IN
        SELECT DISTINCT ec.id_plan_curso
        FROM evaluacion_curso ec
        INNER JOIN plan_curso pc
            ON pc.id_plan_curso = ec.id_plan_curso
        WHERE pc.id_plan = p_id_plan
          AND ec.id_periodo = p_periodo_origen
          AND NOT EXISTS (
              SELECT 1
              FROM evaluacion_curso d
              WHERE d.id_plan_curso = ec.id_plan_curso
                AND d.id_periodo = p_periodo_destino
          )
    LOOP
        PERFORM fn_clonar_esquema_evaluacion(
            v_plan_curso,
            p_periodo_origen,
            p_periodo_destino
        );
        v_total := v_total + 1;
    END LOOP;

    RETURN v_total;
END;
$$;


--
-- Name: fn_es_administrador(bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_es_administrador(p_id_usuario bigint) RETURNS boolean
    LANGUAGE sql STABLE
    AS $$
    SELECT EXISTS (
        SELECT 1
        FROM usuario_rol ur
        INNER JOIN rol r
            ON r.id_rol = ur.id_rol
        WHERE ur.id_usuario = p_id_usuario
          AND r.codigo = 'ADMINISTRADOR'
    );
$$;


--
-- Name: fn_fecha_evaluacion(bigint, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_fecha_evaluacion(p_id_seccion bigint, p_semana integer, p_sesion integer) RETURNS date
    LANGUAGE sql STABLE
    AS $$
    SELECT
        date_trunc('week', p.fecha_inicio)::DATE
        + (p_semana - 1) * 7
        + (h.dia_semana - 1)
    FROM seccion s
    INNER JOIN periodo_academico p
        ON p.id_periodo = s.id_periodo
    INNER JOIN LATERAL (
        SELECT sh.dia_semana
        FROM seccion_horario sh
        WHERE sh.id_seccion = s.id_seccion
        ORDER BY sh.dia_semana, sh.hora_inicio
        OFFSET p_sesion - 1
        LIMIT 1
    ) h ON TRUE
    WHERE s.id_seccion = p_id_seccion;
$$;


--
-- Name: fn_marcar_asistencia(bigint, bigint, boolean, bigint); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_marcar_asistencia(p_id_sesion bigint, p_id_detalle bigint, p_asistio boolean, p_id_usuario bigint) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id_docente BIGINT;
BEGIN
    SELECT id_docente
    INTO v_id_docente
    FROM usuario
    WHERE id_usuario = p_id_usuario
      AND activo = TRUE;

    IF NOT EXISTS (
        SELECT 1
        FROM sesion_clase sc

        INNER JOIN seccion s
            ON s.id_seccion = sc.id_seccion

        WHERE sc.id_sesion = p_id_sesion
          AND sc.estado = 'ABIERTA'
          AND s.id_docente = v_id_docente
    ) THEN
        RAISE EXCEPTION
            'La sesión está cerrada o no pertenece al docente.';
    END IF;

    UPDATE asistencia
    SET asistio = p_asistio
    WHERE id_sesion = p_id_sesion
      AND id_detalle = p_id_detalle;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El estudiante no pertenece a la sesión.';
    END IF;
END;
$$;


--
-- Name: fn_propagar_evaluacion_curso(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_propagar_evaluacion_curso() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO evaluacion (id_seccion, id_evaluacion_curso)
    SELECT s.id_seccion, NEW.id_evaluacion_curso
    FROM seccion s
    WHERE s.id_plan_curso = NEW.id_plan_curso
      AND s.id_periodo = NEW.id_periodo
      AND s.estado <> 'CANCELADA'
    ON CONFLICT ON CONSTRAINT uq_evaluacion DO NOTHING;

    RETURN NEW;
END;
$$;


--
-- Name: fn_proteger_horario_seccion(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_proteger_horario_seccion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        RAISE EXCEPTION
            'El horario de una sección no se puede modificar una vez creado.';
    END IF;

    SELECT estado INTO v_estado
    FROM seccion
    WHERE id_seccion = NEW.id_seccion;

    IF v_estado <> 'BORRADOR' THEN
        RAISE EXCEPTION
            'Solo se pueden registrar horarios mientras la sección está en BORRADOR.';
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_apertura_seccion(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_apertura_seccion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_sesiones_requeridas SMALLINT;
    v_horas_requeridas NUMERIC(4,1);
    v_sesiones_registradas INTEGER;
    v_horas_registradas NUMERIC(8,2);
    v_suma_pesos NUMERIC(7,2);
BEGIN
    IF NEW.estado = 'ABIERTA'
       AND OLD.estado = 'BORRADOR' THEN

        SELECT
            pc.cantidad_sesiones,
            pc.horas_semanales
        INTO
            v_sesiones_requeridas,
            v_horas_requeridas
        FROM plan_curso pc
        WHERE pc.id_plan_curso = NEW.id_plan_curso;

        SELECT
            COUNT(*),
            COALESCE(
                SUM(
                    EXTRACT(
                        EPOCH FROM (hora_fin - hora_inicio)
                    ) / 3600
                ),
                0
            )
        INTO
            v_sesiones_registradas,
            v_horas_registradas
        FROM seccion_horario
        WHERE id_seccion = NEW.id_seccion;

        IF v_sesiones_registradas
           <> v_sesiones_requeridas THEN
            RAISE EXCEPTION
                'El curso requiere % sesiones y la sección tiene %.',
                v_sesiones_requeridas,
                v_sesiones_registradas;
        END IF;

        IF v_horas_registradas
           <> v_horas_requeridas THEN
            RAISE EXCEPTION
                'El horario debe sumar % horas semanales; actualmente suma %.',
                v_horas_requeridas,
                v_horas_registradas;
        END IF;

        SELECT COALESCE(SUM(peso_porcentaje), 0)
        INTO v_suma_pesos
        FROM evaluacion_curso
        WHERE id_plan_curso = NEW.id_plan_curso
          AND id_periodo = NEW.id_periodo;

        IF v_suma_pesos <> 100 THEN
            RAISE EXCEPTION
                'El esquema de evaluaciones del curso debe sumar 100%%; actualmente suma %.',
                v_suma_pesos || '%';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_cambio_docente(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_cambio_docente() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.id_docente IS DISTINCT FROM OLD.id_docente THEN
        IF OLD.estado = 'CANCELADA' THEN
            RAISE EXCEPTION
                'No se puede cambiar el docente de una sección cancelada.';
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM docente
            WHERE id_docente = NEW.id_docente
              AND activo = TRUE
        ) THEN
            RAISE EXCEPTION
                'El nuevo docente no está activo.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_eliminar_evaluacion_curso(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_eliminar_evaluacion_curso() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF (SELECT estado FROM periodo_academico WHERE id_periodo = OLD.id_periodo) <> 'PLANIFICADO' THEN
        RAISE EXCEPTION
            'Solo se pueden eliminar evaluaciones de periodos planificados.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM evaluacion e
        INNER JOIN calificacion c
            ON c.id_evaluacion = e.id_evaluacion
        WHERE e.id_evaluacion_curso = OLD.id_evaluacion_curso
    ) THEN
        RAISE EXCEPTION
            'No se puede eliminar la evaluación %: ya tiene notas registradas.',
            OLD.codigo;
    END IF;

    RETURN OLD;
END;
$$;


--
-- Name: fn_validar_evaluacion_curso(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_evaluacion_curso() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_sesiones SMALLINT;
    v_estado_periodo VARCHAR(20);
    v_suma NUMERIC(7,2);
BEGIN
    SELECT estado INTO v_estado_periodo
    FROM periodo_academico
    WHERE id_periodo = NEW.id_periodo;

    IF v_estado_periodo <> 'PLANIFICADO' THEN
        RAISE EXCEPTION
            'Solo se pueden crear o modificar evaluaciones en periodos planificados.';
    END IF;

    IF TG_OP = 'UPDATE' AND NEW.id_periodo <> OLD.id_periodo THEN
        RAISE EXCEPTION
            'No se puede mover una evaluación a otro periodo.';
    END IF;

    SELECT cantidad_sesiones INTO v_sesiones
    FROM plan_curso
    WHERE id_plan_curso = NEW.id_plan_curso;

    IF NEW.sesion > v_sesiones THEN
        RAISE EXCEPTION
            'El curso tiene % sesión(es) por semana; no existe la sesión %.',
            v_sesiones,
            NEW.sesion;
    END IF;

    SELECT COALESCE(SUM(peso_porcentaje), 0) + NEW.peso_porcentaje
    INTO v_suma
    FROM evaluacion_curso
    WHERE id_plan_curso = NEW.id_plan_curso
      AND id_periodo = NEW.id_periodo
      AND id_evaluacion_curso IS DISTINCT FROM NEW.id_evaluacion_curso;

    IF v_suma > 100 THEN
        RAISE EXCEPTION
            'La suma de pesos del curso no puede superar 100%% (quedaría en %).',
            v_suma || '%';
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_evaluacion_seccion(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_evaluacion_seccion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM seccion s
        INNER JOIN evaluacion_curso ec
            ON ec.id_plan_curso = s.id_plan_curso
           AND ec.id_periodo = s.id_periodo
        WHERE s.id_seccion = NEW.id_seccion
          AND ec.id_evaluacion_curso = NEW.id_evaluacion_curso
    ) THEN
        RAISE EXCEPTION
            'La evaluación no corresponde al curso y periodo de la sección.';
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_inscripcion(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_inscripcion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_periodo_matricula BIGINT;
    v_estudiante_plan BIGINT;
    v_plan_estudiante BIGINT;
    v_periodo_seccion BIGINT;
    v_plan_curso BIGINT;
    v_plan_seccion BIGINT;
    v_curso BIGINT;
    v_estado_seccion VARCHAR(20);
    v_cupo SMALLINT;
    v_inscritos INTEGER;
    v_curso_cruce VARCHAR(150);
    v_dia_cruce SMALLINT;
    v_inicio_cruce TIME;
    v_fin_cruce TIME;
    v_requisito VARCHAR(150);
    v_dias TEXT[] := ARRAY['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
BEGIN
    -- El retiro registra su fecha automáticamente y conserva el cobro.
    IF NEW.estado = 'RETIRADO' THEN
        NEW.fecha_retiro := COALESCE(NEW.fecha_retiro, CURRENT_DATE);
    ELSE
        NEW.fecha_retiro := NULL;
    END IF;

    SELECT m.id_periodo, m.id_estudiante_plan, ep.id_plan
    INTO v_periodo_matricula, v_estudiante_plan, v_plan_estudiante
    FROM matricula m
    INNER JOIN estudiante_plan ep
        ON ep.id_estudiante_plan = m.id_estudiante_plan
    WHERE m.id_matricula = NEW.id_matricula;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'La matrícula % no existe.',
            NEW.id_matricula;
    END IF;

    SELECT s.id_periodo, s.id_plan_curso, pc.id_plan, pc.id_curso, s.estado, s.cupo
    INTO v_periodo_seccion, v_plan_curso, v_plan_seccion, v_curso, v_estado_seccion, v_cupo
    FROM seccion s
    INNER JOIN plan_curso pc
        ON pc.id_plan_curso = s.id_plan_curso
    WHERE s.id_seccion = NEW.id_seccion;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'La sección % no existe o no tiene un curso asociado.',
            NEW.id_seccion;
    END IF;

    IF v_periodo_matricula <> v_periodo_seccion THEN
        RAISE EXCEPTION
            'La sección y la matrícula pertenecen a periodos académicos diferentes.';
    END IF;

    -- Las validaciones de inscripción solo aplican al inscribir
    -- (o reinscribir / cambiar de sección), no al retirarse.
    IF NEW.estado <> 'INSCRITO' THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE'
       AND OLD.estado = 'INSCRITO'
       AND OLD.id_seccion = NEW.id_seccion
       AND OLD.id_matricula = NEW.id_matricula THEN
        RETURN NEW;
    END IF;

    IF v_plan_seccion <> v_plan_estudiante THEN
        RAISE EXCEPTION
            'El curso de la sección no pertenece al plan de estudios del estudiante.';
    END IF;

    IF v_estado_seccion <> 'ABIERTA' THEN
        RAISE EXCEPTION
            'La sección no está abierta para matrícula.';
    END IF;

    -- Cupo
    SELECT COUNT(*)
    INTO v_inscritos
    FROM detalle_matricula dm
    WHERE dm.id_seccion = NEW.id_seccion
      AND dm.estado = 'INSCRITO'
      AND dm.id_detalle IS DISTINCT FROM NEW.id_detalle;

    IF v_inscritos >= v_cupo THEN
        RAISE EXCEPTION
            'La sección no tiene cupos disponibles (% de %).',
            v_inscritos,
            v_cupo;
    END IF;

    -- Mismo curso en otra sección del periodo
    IF EXISTS (
        SELECT 1
        FROM detalle_matricula dm
        INNER JOIN seccion s
            ON s.id_seccion = dm.id_seccion
        INNER JOIN plan_curso pc
            ON pc.id_plan_curso = s.id_plan_curso
        WHERE dm.id_matricula = NEW.id_matricula
          AND dm.estado = 'INSCRITO'
          AND pc.id_curso = v_curso
          AND dm.id_detalle IS DISTINCT FROM NEW.id_detalle
    ) THEN
        RAISE EXCEPTION
            'El estudiante ya está inscrito en otra sección de este curso durante el mismo periodo.';
    END IF;

    -- Cruce de horarios
    SELECT c.nombre, h2.dia_semana, h2.hora_inicio, h2.hora_fin
    INTO v_curso_cruce, v_dia_cruce, v_inicio_cruce, v_fin_cruce
    FROM seccion_horario h1
    INNER JOIN detalle_matricula dm
        ON dm.id_matricula = NEW.id_matricula
       AND dm.estado = 'INSCRITO'
       AND dm.id_detalle IS DISTINCT FROM NEW.id_detalle
    INNER JOIN seccion_horario h2
        ON h2.id_seccion = dm.id_seccion
       AND h2.dia_semana = h1.dia_semana
       AND h1.hora_inicio < h2.hora_fin
       AND h2.hora_inicio < h1.hora_fin
    INNER JOIN seccion s2
        ON s2.id_seccion = dm.id_seccion
    INNER JOIN plan_curso pc2
        ON pc2.id_plan_curso = s2.id_plan_curso
    INNER JOIN curso c
        ON c.id_curso = pc2.id_curso
    WHERE h1.id_seccion = NEW.id_seccion
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION
            'Cruce de horario con % (% de % a %).',
            v_curso_cruce,
            v_dias[v_dia_cruce],
            to_char(v_inicio_cruce, 'HH24:MI'),
            to_char(v_fin_cruce, 'HH24:MI');
    END IF;

    -- Prerrequisitos aprobados en periodos que empezaron antes que el de la matrícula
    -- (antes contaba cualquier otro periodo, incluso uno posterior)
    SELECT c.nombre
    INTO v_requisito
    FROM plan_curso_prerrequisito pr
    INNER JOIN plan_curso pcr
        ON pcr.id_plan_curso = pr.id_plan_curso_requisito
    INNER JOIN curso c
        ON c.id_curso = pcr.id_curso
    WHERE pr.id_plan_curso = v_plan_curso
      AND NOT EXISTS (
          SELECT 1
          FROM matricula m2
          INNER JOIN periodo_academico p2
              ON p2.id_periodo = m2.id_periodo
          INNER JOIN detalle_matricula dm2
              ON dm2.id_matricula = m2.id_matricula
          INNER JOIN seccion s2
              ON s2.id_seccion = dm2.id_seccion
          INNER JOIN v_resultado_curso r
              ON r.id_detalle = dm2.id_detalle
          WHERE m2.id_estudiante_plan = v_estudiante_plan
            AND p2.fecha_inicio < (SELECT fecha_inicio FROM periodo_academico WHERE id_periodo = v_periodo_matricula)
            AND s2.id_plan_curso = pr.id_plan_curso_requisito
            AND r.resultado = 'APROBADO'
      )
    ORDER BY c.nombre
    LIMIT 1;

    IF FOUND THEN
        RAISE EXCEPTION
            'Falta aprobar el prerrequisito: %.',
            v_requisito;
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_matricula(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_matricula() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_periodo periodo_academico%ROWTYPE;
BEGIN
    -- Solo al registrarla o al reactivar una anulada
    IF TG_OP = 'UPDATE'
       AND NOT (OLD.estado = 'ANULADA' AND NEW.estado <> 'ANULADA') THEN
        RETURN NEW;
    END IF;

    SELECT *
    INTO v_periodo
    FROM periodo_academico
    WHERE id_periodo = NEW.id_periodo;

    IF v_periodo.estado = 'CERRADO' THEN
        RAISE EXCEPTION
            'El periodo % ya está cerrado.',
            v_periodo.codigo;
    END IF;

    IF NEW.fecha_matricula NOT BETWEEN v_periodo.inicio_matricula AND v_periodo.fin_matricula THEN
        RAISE EXCEPTION
            'La matrícula del periodo % es del % al %.',
            v_periodo.codigo,
            to_char(v_periodo.inicio_matricula, 'DD/MM/YYYY'),
            to_char(v_periodo.fin_matricula, 'DD/MM/YYYY');
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_plazo_calificacion(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_plazo_calificacion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_fecha DATE;
BEGIN
    -- Guardar sin cambiar la nota no requiere validación.
    IF TG_OP = 'UPDATE'
       AND NEW.nota = OLD.nota THEN
        RETURN NEW;
    END IF;

    NEW.motivo_cambio := NULLIF(trim(NEW.motivo_cambio), '');

    SELECT fecha_efectiva
    INTO v_fecha
    FROM v_evaluacion_seccion
    WHERE id_evaluacion = NEW.id_evaluacion;

    IF v_fecha IS NULL THEN
        RAISE EXCEPTION
            'La evaluación no tiene fecha: la sección no tiene horario para la sesión indicada.';
    END IF;

    IF CURRENT_DATE BETWEEN v_fecha AND v_fecha + 7 THEN
        RETURN NEW;
    END IF;

    IF fn_es_administrador(NEW.registrado_por)
       AND NEW.motivo_cambio IS NOT NULL THEN
        RETURN NEW;
    END IF;

    IF CURRENT_DATE < v_fecha THEN
        RAISE EXCEPTION
            'Aún no se pueden registrar notas: la evaluación es el %.',
            to_char(v_fecha, 'DD/MM/YYYY');
    END IF;

    RAISE EXCEPTION
        'El plazo para registrar notas de esta evaluación venció el %.',
        to_char(v_fecha + 7, 'DD/MM/YYYY');
END;
$$;


--
-- Name: fn_validar_prerrequisito(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_prerrequisito() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_plan_curso BIGINT;
    v_plan_requisito BIGINT;
BEGIN
    SELECT id_plan INTO v_plan_curso
    FROM plan_curso
    WHERE id_plan_curso = NEW.id_plan_curso;

    SELECT id_plan INTO v_plan_requisito
    FROM plan_curso
    WHERE id_plan_curso = NEW.id_plan_curso_requisito;

    -- Ambos cursos deben pertenecer al mismo plan de estudios.
    IF v_plan_curso IS DISTINCT FROM v_plan_requisito THEN
        RAISE EXCEPTION
            'El curso y su prerrequisito deben pertenecer al mismo plan de estudios.';
    END IF;

    -- Evitar ciclos: el requisito no puede depender (directa o
    -- indirectamente) del curso que lo requiere.
    IF EXISTS (
        WITH RECURSIVE cadena AS (
            SELECT pr.id_plan_curso_requisito AS id
            FROM plan_curso_prerrequisito pr
            WHERE pr.id_plan_curso = NEW.id_plan_curso_requisito

            UNION

            SELECT pr.id_plan_curso_requisito
            FROM plan_curso_prerrequisito pr
            INNER JOIN cadena c
                ON c.id = pr.id_plan_curso
        )
        SELECT 1
        FROM cadena
        WHERE id = NEW.id_plan_curso
    ) THEN
        RAISE EXCEPTION
            'El prerrequisito genera un ciclo en la malla curricular.';
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_resolucion_solicitud(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_resolucion_solicitud() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.estado <> 'PENDIENTE' THEN
        RAISE EXCEPTION 'La solicitud ya fue resuelta.';
    END IF;

    -- Solo cambia el estado y los datos de la resolución
    IF NEW.tipo IS DISTINCT FROM OLD.tipo
       OR NEW.id_evaluacion IS DISTINCT FROM OLD.id_evaluacion
       OR NEW.id_horario IS DISTINCT FROM OLD.id_horario
       OR NEW.fecha_original IS DISTINCT FROM OLD.fecha_original
       OR NEW.fecha_nueva IS DISTINCT FROM OLD.fecha_nueva
       OR NEW.hora_inicio_nueva IS DISTINCT FROM OLD.hora_inicio_nueva
       OR NEW.hora_fin_nueva IS DISTINCT FROM OLD.hora_fin_nueva
       OR NEW.motivo IS DISTINCT FROM OLD.motivo
       OR NEW.solicitado_por IS DISTINCT FROM OLD.solicitado_por
       OR NEW.solicitado_en IS DISTINCT FROM OLD.solicitado_en THEN
        RAISE EXCEPTION 'Los datos de una solicitud no se pueden modificar.';
    END IF;

    IF NEW.estado = 'PENDIENTE' THEN
        RETURN NEW;
    END IF;

    IF NOT fn_es_administrador(NEW.resuelto_por) THEN
        RAISE EXCEPTION 'Solo un administrador puede resolver solicitudes.';
    END IF;

    NEW.resuelto_en := CURRENT_TIMESTAMP;
    NEW.comentario_resolucion := NULLIF(trim(NEW.comentario_resolucion), '');

    IF NEW.estado = 'APROBADA' THEN
        IF NEW.fecha_nueva < CURRENT_DATE THEN
            RAISE EXCEPTION 'La nueva fecha ya pasó: no se puede aprobar.';
        END IF;

        IF NEW.tipo = 'EVALUACION'
           AND EXISTS (SELECT 1 FROM calificacion WHERE id_evaluacion = NEW.id_evaluacion) THEN
            RAISE EXCEPTION 'La evaluación ya tiene notas registradas: no se puede reprogramar.';
        END IF;

        IF NEW.tipo = 'CLASE'
           AND EXISTS (
               SELECT 1 FROM sesion_clase
               WHERE id_horario = NEW.id_horario AND fecha = NEW.fecha_original
           ) THEN
            RAISE EXCEPTION 'La clase original ya tiene asistencia registrada.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_solicitud_reprogramacion(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_solicitud_reprogramacion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_id_seccion BIGINT;
    v_dia_semana SMALLINT;
    v_estado_seccion VARCHAR(20);
    v_docente_seccion BIGINT;
    v_docente_usuario BIGINT;
    v_inicio DATE;
    v_fin DATE;
    v_estado_periodo VARCHAR(20);
    v_fecha_movida DATE;
BEGIN
    NEW.estado := 'PENDIENTE';
    NEW.resuelto_por := NULL;
    NEW.resuelto_en := NULL;
    NEW.comentario_resolucion := NULL;
    NEW.solicitado_en := CURRENT_TIMESTAMP;

    IF NEW.tipo = 'EVALUACION' THEN
        -- La fecha original es la fecha efectiva actual de la evaluación
        SELECT v.id_seccion, v.fecha_efectiva
        INTO v_id_seccion, NEW.fecha_original
        FROM v_evaluacion_seccion v
        WHERE v.id_evaluacion = NEW.id_evaluacion;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'La evaluación no existe.';
        END IF;

        IF NEW.fecha_original IS NULL THEN
            RAISE EXCEPTION 'La evaluación no tiene fecha programada.';
        END IF;

        IF EXISTS (SELECT 1 FROM calificacion WHERE id_evaluacion = NEW.id_evaluacion) THEN
            RAISE EXCEPTION 'La evaluación ya tiene notas registradas: no se puede reprogramar.';
        END IF;

        IF EXISTS (
            SELECT 1 FROM solicitud_reprogramacion
            WHERE id_evaluacion = NEW.id_evaluacion AND estado = 'PENDIENTE'
        ) THEN
            RAISE EXCEPTION 'Ya hay una solicitud pendiente para esta evaluación.';
        END IF;
    ELSE
        SELECT sh.id_seccion, sh.dia_semana
        INTO v_id_seccion, v_dia_semana
        FROM seccion_horario sh
        WHERE sh.id_horario = NEW.id_horario;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'El horario no existe.';
        END IF;

        IF EXTRACT(ISODOW FROM NEW.fecha_original) <> v_dia_semana THEN
            RAISE EXCEPTION 'La fecha original no corresponde al día de ese horario.';
        END IF;

        IF NEW.fecha_original < CURRENT_DATE THEN
            RAISE EXCEPTION 'Solo se pueden reprogramar clases que aún no ocurren.';
        END IF;

        IF EXISTS (
            SELECT 1 FROM sesion_clase
            WHERE id_horario = NEW.id_horario AND fecha = NEW.fecha_original
        ) THEN
            RAISE EXCEPTION 'Esa clase ya tiene asistencia registrada.';
        END IF;

        SELECT fecha_nueva INTO v_fecha_movida
        FROM solicitud_reprogramacion
        WHERE tipo = 'CLASE' AND estado = 'APROBADA'
          AND id_horario = NEW.id_horario AND fecha_original = NEW.fecha_original;

        IF FOUND THEN
            RAISE EXCEPTION 'Esa clase ya fue reprogramada al %.', to_char(v_fecha_movida, 'DD/MM/YYYY');
        END IF;

        IF EXISTS (
            SELECT 1 FROM solicitud_reprogramacion
            WHERE tipo = 'CLASE' AND estado = 'PENDIENTE'
              AND id_horario = NEW.id_horario AND fecha_original = NEW.fecha_original
        ) THEN
            RAISE EXCEPTION 'Ya hay una solicitud pendiente para esa clase.';
        END IF;
    END IF;

    SELECT s.estado, s.id_docente, p.fecha_inicio, p.fecha_fin, p.estado
    INTO v_estado_seccion, v_docente_seccion, v_inicio, v_fin, v_estado_periodo
    FROM seccion s
    INNER JOIN periodo_academico p
        ON p.id_periodo = s.id_periodo
    WHERE s.id_seccion = v_id_seccion;

    SELECT id_docente INTO v_docente_usuario
    FROM usuario
    WHERE id_usuario = NEW.solicitado_por;

    IF v_docente_usuario IS DISTINCT FROM v_docente_seccion THEN
        RAISE EXCEPTION 'Solo el docente a cargo de la sección puede solicitar la reprogramación.';
    END IF;

    IF v_estado_seccion <> 'ABIERTA' OR v_estado_periodo = 'CERRADO' THEN
        RAISE EXCEPTION 'La sección no está abierta o el periodo ya cerró.';
    END IF;

    IF NEW.fecha_nueva < CURRENT_DATE THEN
        RAISE EXCEPTION 'La nueva fecha no puede ser anterior a hoy.';
    END IF;

    IF NEW.fecha_nueva < v_inicio OR NEW.fecha_nueva > v_fin THEN
        RAISE EXCEPTION 'La nueva fecha debe estar dentro del periodo académico (% al %).',
            to_char(v_inicio, 'DD/MM/YYYY'), to_char(v_fin, 'DD/MM/YYYY');
    END IF;

    IF NEW.tipo = 'EVALUACION' AND NEW.fecha_nueva = NEW.fecha_original THEN
        RAISE EXCEPTION 'La nueva fecha es igual a la fecha actual de la evaluación.';
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_usuario_docente(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_usuario_docente() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.id_docente IS NULL
       AND EXISTS (
           SELECT 1
           FROM usuario_rol ur
           INNER JOIN rol r
               ON r.id_rol = ur.id_rol
           WHERE ur.id_usuario = NEW.id_usuario
             AND r.codigo = 'DOCENTE'
       ) THEN
        RAISE EXCEPTION
            'El usuario tiene el rol DOCENTE: debe estar asociado a un docente.';
    END IF;

    RETURN NEW;
END;
$$;


--
-- Name: fn_validar_usuario_rol(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fn_validar_usuario_rol() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM rol r
        INNER JOIN usuario u
            ON u.id_usuario = NEW.id_usuario
        WHERE r.id_rol = NEW.id_rol
          AND r.codigo = 'DOCENTE'
          AND u.id_docente IS NULL
    ) THEN
        RAISE EXCEPTION
            'Solo un usuario asociado a un docente puede tener el rol DOCENTE.';
    END IF;

    RETURN NEW;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: asistencia; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.asistencia (
    id_asistencia bigint NOT NULL,
    id_sesion bigint NOT NULL,
    id_detalle bigint NOT NULL,
    asistio boolean DEFAULT true NOT NULL
);


--
-- Name: asistencia_id_asistencia_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.asistencia ALTER COLUMN id_asistencia ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.asistencia_id_asistencia_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: calificacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.calificacion (
    id_calificacion bigint NOT NULL,
    id_detalle bigint NOT NULL,
    id_evaluacion bigint NOT NULL,
    nota numeric(4,2) NOT NULL,
    registrado_por bigint NOT NULL,
    registrado_en timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    motivo_cambio character varying(250),
    CONSTRAINT ck_calificacion_nota CHECK (((nota >= (0)::numeric) AND (nota <= (20)::numeric)))
);


--
-- Name: calificacion_auditoria; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.calificacion_auditoria (
    id_auditoria bigint NOT NULL,
    id_calificacion bigint NOT NULL,
    nota_anterior numeric(4,2),
    nota_nueva numeric(4,2) NOT NULL,
    id_usuario bigint NOT NULL,
    motivo character varying(250),
    fuera_de_plazo boolean NOT NULL,
    registrado_en timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_auditoria_motivo CHECK (((fuera_de_plazo = false) OR (COALESCE(length(TRIM(BOTH FROM motivo)), 0) > 0)))
);


--
-- Name: calificacion_auditoria_id_auditoria_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.calificacion_auditoria ALTER COLUMN id_auditoria ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.calificacion_auditoria_id_auditoria_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: calificacion_id_calificacion_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.calificacion ALTER COLUMN id_calificacion ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.calificacion_id_calificacion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: carrera; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.carrera (
    id_carrera bigint NOT NULL,
    codigo character varying(20) NOT NULL,
    nombre character varying(150) NOT NULL,
    activa boolean DEFAULT true NOT NULL
);


--
-- Name: carrera_id_carrera_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.carrera ALTER COLUMN id_carrera ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.carrera_id_carrera_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: curso; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.curso (
    id_curso bigint NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(150) NOT NULL,
    tipo character varying(20) DEFAULT 'OBLIGATORIO'::character varying NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    CONSTRAINT ck_curso_tipo CHECK (((tipo)::text = ANY ((ARRAY['OBLIGATORIO'::character varying, 'ELECTIVO'::character varying])::text[])))
);


--
-- Name: curso_id_curso_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.curso ALTER COLUMN id_curso ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.curso_id_curso_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: detalle_matricula; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.detalle_matricula (
    id_detalle bigint NOT NULL,
    id_matricula bigint NOT NULL,
    id_seccion bigint NOT NULL,
    estado character varying(20) DEFAULT 'INSCRITO'::character varying NOT NULL,
    fecha_retiro date,
    CONSTRAINT ck_detalle_estado CHECK (((estado)::text = ANY ((ARRAY['INSCRITO'::character varying, 'RETIRADO'::character varying])::text[]))),
    CONSTRAINT ck_detalle_retiro CHECK (((((estado)::text = 'INSCRITO'::text) AND (fecha_retiro IS NULL)) OR (((estado)::text = 'RETIRADO'::text) AND (fecha_retiro IS NOT NULL))))
);


--
-- Name: detalle_matricula_id_detalle_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.detalle_matricula ALTER COLUMN id_detalle ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.detalle_matricula_id_detalle_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: docente; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.docente (
    id_docente bigint NOT NULL,
    codigo character varying(20) NOT NULL,
    tipo_documento character varying(20) NOT NULL,
    numero_documento character varying(20) NOT NULL,
    nombres character varying(100) NOT NULL,
    apellidos character varying(100) NOT NULL,
    correo character varying(150),
    telefono character varying(20),
    activo boolean DEFAULT true NOT NULL,
    CONSTRAINT ck_docente_correo CHECK (((correo IS NULL) OR ((correo)::text ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'::text))),
    CONSTRAINT ck_docente_dni CHECK ((((tipo_documento)::text <> 'DNI'::text) OR ((numero_documento)::text ~ '^[0-9]{8}$'::text))),
    CONSTRAINT ck_docente_tipo_documento CHECK (((tipo_documento)::text = ANY ((ARRAY['DNI'::character varying, 'CE'::character varying, 'PASAPORTE'::character varying, 'OTRO'::character varying])::text[])))
);


--
-- Name: docente_id_docente_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.docente ALTER COLUMN id_docente ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.docente_id_docente_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: estudiante; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.estudiante (
    id_estudiante bigint NOT NULL,
    codigo character varying(20) NOT NULL,
    tipo_documento character varying(20) NOT NULL,
    numero_documento character varying(20) NOT NULL,
    nombres character varying(100) NOT NULL,
    apellidos character varying(100) NOT NULL,
    fecha_nacimiento date,
    correo character varying(150),
    telefono character varying(20),
    estado character varying(20) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_estudiante_correo CHECK (((correo IS NULL) OR ((correo)::text ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'::text))),
    CONSTRAINT ck_estudiante_dni CHECK ((((tipo_documento)::text <> 'DNI'::text) OR ((numero_documento)::text ~ '^[0-9]{8}$'::text))),
    CONSTRAINT ck_estudiante_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'INACTIVO'::character varying, 'EGRESADO'::character varying, 'RETIRADO'::character varying])::text[]))),
    CONSTRAINT ck_estudiante_tipo_documento CHECK (((tipo_documento)::text = ANY ((ARRAY['DNI'::character varying, 'CE'::character varying, 'PASAPORTE'::character varying, 'OTRO'::character varying])::text[])))
);


--
-- Name: estudiante_id_estudiante_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.estudiante ALTER COLUMN id_estudiante ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.estudiante_id_estudiante_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: estudiante_plan; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.estudiante_plan (
    id_estudiante_plan bigint NOT NULL,
    id_estudiante bigint NOT NULL,
    id_plan bigint NOT NULL,
    fecha_ingreso date NOT NULL,
    estado character varying(20) DEFAULT 'ACTIVO'::character varying NOT NULL,
    CONSTRAINT ck_estudiante_plan_estado CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'FINALIZADO'::character varying, 'RETIRADO'::character varying])::text[])))
);


--
-- Name: estudiante_plan_id_estudiante_plan_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.estudiante_plan ALTER COLUMN id_estudiante_plan ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.estudiante_plan_id_estudiante_plan_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: evaluacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.evaluacion (
    id_evaluacion bigint NOT NULL,
    id_seccion bigint NOT NULL,
    id_evaluacion_curso bigint NOT NULL
);


--
-- Name: evaluacion_curso; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.evaluacion_curso (
    id_evaluacion_curso bigint NOT NULL,
    id_plan_curso bigint NOT NULL,
    id_periodo bigint NOT NULL,
    codigo character varying(20) NOT NULL,
    nombre character varying(100) NOT NULL,
    peso_porcentaje numeric(5,2) NOT NULL,
    semana smallint NOT NULL,
    sesion smallint NOT NULL,
    CONSTRAINT ck_evaluacion_curso_peso CHECK (((peso_porcentaje > (0)::numeric) AND (peso_porcentaje <= (100)::numeric))),
    CONSTRAINT ck_evaluacion_curso_semana CHECK (((semana >= 1) AND (semana <= 18))),
    CONSTRAINT ck_evaluacion_curso_sesion CHECK ((sesion = ANY (ARRAY[1, 2])))
);


--
-- Name: TABLE evaluacion_curso; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.evaluacion_curso IS 'Esquema de evaluaciones de un curso del plan en un periodo. Se replica automáticamente en cada sección.';


--
-- Name: COLUMN evaluacion_curso.sesion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.evaluacion_curso.sesion IS '1 = primer horario de la sección en la semana, 2 = segundo horario';


--
-- Name: evaluacion_curso_id_evaluacion_curso_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.evaluacion_curso ALTER COLUMN id_evaluacion_curso ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.evaluacion_curso_id_evaluacion_curso_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: evaluacion_id_evaluacion_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.evaluacion ALTER COLUMN id_evaluacion ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.evaluacion_id_evaluacion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: matricula; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.matricula (
    id_matricula bigint NOT NULL,
    id_estudiante_plan bigint NOT NULL,
    id_periodo bigint NOT NULL,
    fecha_matricula date DEFAULT CURRENT_DATE NOT NULL,
    estado character varying(20) DEFAULT 'REGISTRADA'::character varying NOT NULL,
    registrado_por bigint NOT NULL,
    CONSTRAINT ck_matricula_estado CHECK (((estado)::text = ANY ((ARRAY['REGISTRADA'::character varying, 'CONFIRMADA'::character varying, 'ANULADA'::character varying])::text[])))
);


--
-- Name: matricula_id_matricula_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.matricula ALTER COLUMN id_matricula ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.matricula_id_matricula_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: pago; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pago (
    id_pago bigint NOT NULL,
    id_matricula bigint NOT NULL,
    tipo_pago character varying(20) NOT NULL,
    numero_mensualidad smallint,
    monto numeric(10,2) NOT NULL,
    fecha_pago date DEFAULT CURRENT_DATE NOT NULL,
    medio_pago character varying(20) NOT NULL,
    referencia character varying(100),
    estado character varying(20) DEFAULT 'CONFIRMADO'::character varying NOT NULL,
    registrado_por bigint NOT NULL,
    CONSTRAINT ck_pago_estado CHECK (((estado)::text = ANY ((ARRAY['CONFIRMADO'::character varying, 'ANULADO'::character varying])::text[]))),
    CONSTRAINT ck_pago_medio CHECK (((medio_pago)::text = ANY ((ARRAY['EFECTIVO'::character varying, 'TARJETA'::character varying, 'TRANSFERENCIA'::character varying, 'DEPOSITO'::character varying])::text[]))),
    CONSTRAINT ck_pago_monto CHECK ((monto > (0)::numeric)),
    CONSTRAINT ck_pago_numero CHECK (((((tipo_pago)::text = 'MATRICULA'::text) AND (numero_mensualidad IS NULL)) OR (((tipo_pago)::text = 'MENSUALIDAD'::text) AND (numero_mensualidad > 0)))),
    CONSTRAINT ck_pago_tipo CHECK (((tipo_pago)::text = ANY ((ARRAY['MATRICULA'::character varying, 'MENSUALIDAD'::character varying])::text[])))
);


--
-- Name: TABLE pago; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.pago IS 'Pagos de la matrícula. Ninguna regla académica depende de los pagos: no bloquean matrícula, asistencia ni calificaciones.';


--
-- Name: pago_id_pago_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.pago ALTER COLUMN id_pago ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.pago_id_pago_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: periodo_academico; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.periodo_academico (
    id_periodo bigint NOT NULL,
    codigo character varying(20) NOT NULL,
    fecha_inicio date NOT NULL,
    fecha_fin date NOT NULL,
    inicio_matricula date NOT NULL,
    fin_matricula date NOT NULL,
    estado character varying(20) DEFAULT 'PLANIFICADO'::character varying NOT NULL,
    CONSTRAINT ck_periodo_estado CHECK (((estado)::text = ANY ((ARRAY['PLANIFICADO'::character varying, 'EN_CURSO'::character varying, 'CERRADO'::character varying])::text[]))),
    CONSTRAINT ck_periodo_fechas CHECK ((fecha_fin >= fecha_inicio)),
    CONSTRAINT ck_periodo_matricula CHECK ((fin_matricula >= inicio_matricula))
);


--
-- Name: periodo_academico_id_periodo_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.periodo_academico ALTER COLUMN id_periodo ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.periodo_academico_id_periodo_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: plan_curso; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.plan_curso (
    id_plan_curso bigint NOT NULL,
    id_plan bigint NOT NULL,
    id_curso bigint NOT NULL,
    ciclo smallint NOT NULL,
    creditos numeric(4,1) NOT NULL,
    horas_semanales numeric(4,1) NOT NULL,
    cantidad_sesiones smallint NOT NULL,
    CONSTRAINT ck_plan_curso_ciclo CHECK (((ciclo >= 1) AND (ciclo <= 20))),
    CONSTRAINT ck_plan_curso_creditos CHECK ((creditos > (0)::numeric)),
    CONSTRAINT ck_plan_curso_horas CHECK ((horas_semanales > (0)::numeric)),
    CONSTRAINT ck_plan_curso_sesiones CHECK ((cantidad_sesiones = ANY (ARRAY[1, 2])))
);


--
-- Name: plan_curso_id_plan_curso_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.plan_curso ALTER COLUMN id_plan_curso ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.plan_curso_id_plan_curso_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: plan_curso_prerrequisito; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.plan_curso_prerrequisito (
    id_plan_curso bigint NOT NULL,
    id_plan_curso_requisito bigint NOT NULL,
    CONSTRAINT ck_prerrequisito_distinto CHECK ((id_plan_curso <> id_plan_curso_requisito))
);


--
-- Name: plan_estudio; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.plan_estudio (
    id_plan bigint NOT NULL,
    id_carrera bigint NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(150) NOT NULL,
    cantidad_ciclos smallint DEFAULT 10 NOT NULL,
    estado character varying(20) DEFAULT 'BORRADOR'::character varying NOT NULL,
    CONSTRAINT ck_plan_ciclos CHECK (((cantidad_ciclos >= 1) AND (cantidad_ciclos <= 20))),
    CONSTRAINT ck_plan_estado CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'VIGENTE'::character varying, 'INACTIVO'::character varying])::text[])))
);


--
-- Name: plan_estudio_id_plan_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.plan_estudio ALTER COLUMN id_plan ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.plan_estudio_id_plan_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: rol; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rol (
    id_rol bigint NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(100) NOT NULL
);


--
-- Name: rol_id_rol_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.rol ALTER COLUMN id_rol ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.rol_id_rol_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: seccion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.seccion (
    id_seccion bigint NOT NULL,
    id_plan_curso bigint NOT NULL,
    id_periodo bigint NOT NULL,
    id_docente bigint NOT NULL,
    codigo character varying(20) NOT NULL,
    cupo smallint NOT NULL,
    estado character varying(20) DEFAULT 'BORRADOR'::character varying NOT NULL,
    CONSTRAINT ck_seccion_cupo CHECK ((cupo > 0)),
    CONSTRAINT ck_seccion_estado CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'ABIERTA'::character varying, 'CERRADA'::character varying, 'CANCELADA'::character varying])::text[])))
);


--
-- Name: seccion_docente_historial; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.seccion_docente_historial (
    id_historial bigint NOT NULL,
    id_seccion bigint NOT NULL,
    id_docente_anterior bigint NOT NULL,
    id_docente_nuevo bigint NOT NULL,
    motivo character varying(250) NOT NULL,
    cambiado_por bigint NOT NULL,
    cambiado_en timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_historial_docentes CHECK ((id_docente_anterior <> id_docente_nuevo)),
    CONSTRAINT ck_historial_motivo CHECK ((length(TRIM(BOTH FROM motivo)) > 0))
);


--
-- Name: seccion_docente_historial_id_historial_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.seccion_docente_historial ALTER COLUMN id_historial ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.seccion_docente_historial_id_historial_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: seccion_horario; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.seccion_horario (
    id_horario bigint NOT NULL,
    id_seccion bigint NOT NULL,
    dia_semana smallint NOT NULL,
    hora_inicio time without time zone NOT NULL,
    hora_fin time without time zone NOT NULL,
    aula character varying(30),
    modalidad character varying(20) DEFAULT 'PRESENCIAL'::character varying NOT NULL,
    CONSTRAINT ck_horario_dia CHECK (((dia_semana >= 1) AND (dia_semana <= 7))),
    CONSTRAINT ck_horario_horas CHECK ((hora_fin > hora_inicio)),
    CONSTRAINT ck_horario_modalidad CHECK (((modalidad)::text = ANY ((ARRAY['PRESENCIAL'::character varying, 'VIRTUAL'::character varying])::text[])))
);


--
-- Name: COLUMN seccion_horario.dia_semana; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.seccion_horario.dia_semana IS '1 lunes, 2 martes, 3 miércoles, 4 jueves, 5 viernes, 6 sábado y 7 domingo';


--
-- Name: seccion_horario_id_horario_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.seccion_horario ALTER COLUMN id_horario ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.seccion_horario_id_horario_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: seccion_id_seccion_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.seccion ALTER COLUMN id_seccion ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.seccion_id_seccion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: sesion_clase; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sesion_clase (
    id_sesion bigint NOT NULL,
    id_seccion bigint NOT NULL,
    id_horario bigint NOT NULL,
    fecha date NOT NULL,
    tema character varying(250),
    estado character varying(20) DEFAULT 'ABIERTA'::character varying NOT NULL,
    abierta_por bigint NOT NULL,
    abierta_en timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    cerrada_por bigint,
    cerrada_en timestamp with time zone,
    CONSTRAINT ck_sesion_cierre CHECK (((((estado)::text = 'ABIERTA'::text) AND (cerrada_por IS NULL) AND (cerrada_en IS NULL)) OR (((estado)::text = 'CERRADA'::text) AND (cerrada_por IS NOT NULL) AND (cerrada_en IS NOT NULL)))),
    CONSTRAINT ck_sesion_estado CHECK (((estado)::text = ANY ((ARRAY['ABIERTA'::character varying, 'CERRADA'::character varying])::text[])))
);


--
-- Name: sesion_clase_id_sesion_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.sesion_clase ALTER COLUMN id_sesion ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.sesion_clase_id_sesion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: solicitud_reprogramacion; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solicitud_reprogramacion (
    id_solicitud bigint NOT NULL,
    tipo character varying(20) NOT NULL,
    id_evaluacion bigint,
    id_horario bigint,
    fecha_original date NOT NULL,
    fecha_nueva date NOT NULL,
    hora_inicio_nueva time without time zone,
    hora_fin_nueva time without time zone,
    motivo character varying(250) NOT NULL,
    estado character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    solicitado_por bigint NOT NULL,
    solicitado_en timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resuelto_por bigint,
    resuelto_en timestamp with time zone,
    comentario_resolucion character varying(250),
    CONSTRAINT ck_solicitud_datos_tipo CHECK (((((tipo)::text = 'EVALUACION'::text) AND (id_evaluacion IS NOT NULL) AND (id_horario IS NULL) AND (hora_inicio_nueva IS NULL) AND (hora_fin_nueva IS NULL)) OR (((tipo)::text = 'CLASE'::text) AND (id_horario IS NOT NULL) AND (id_evaluacion IS NULL) AND (hora_inicio_nueva IS NOT NULL) AND (hora_fin_nueva > hora_inicio_nueva)))),
    CONSTRAINT ck_solicitud_estado CHECK (((estado)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'APROBADA'::character varying, 'RECHAZADA'::character varying])::text[]))),
    CONSTRAINT ck_solicitud_motivo CHECK ((length(TRIM(BOTH FROM motivo)) > 0)),
    CONSTRAINT ck_solicitud_resolucion CHECK (((((estado)::text = 'PENDIENTE'::text) AND (resuelto_por IS NULL) AND (resuelto_en IS NULL) AND (comentario_resolucion IS NULL)) OR (((estado)::text = 'APROBADA'::text) AND (resuelto_por IS NOT NULL) AND (resuelto_en IS NOT NULL)) OR (((estado)::text = 'RECHAZADA'::text) AND (resuelto_por IS NOT NULL) AND (resuelto_en IS NOT NULL) AND (COALESCE(length(TRIM(BOTH FROM comentario_resolucion)), 0) > 0)))),
    CONSTRAINT ck_solicitud_tipo CHECK (((tipo)::text = ANY ((ARRAY['CLASE'::character varying, 'EVALUACION'::character varying])::text[])))
);


--
-- Name: TABLE solicitud_reprogramacion; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.solicitud_reprogramacion IS 'Solicitudes del docente para reprogramar una clase (nueva fecha y horas) o una evaluación (nueva fecha). Las resuelve un administrador.';


--
-- Name: COLUMN solicitud_reprogramacion.fecha_original; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.solicitud_reprogramacion.fecha_original IS 'Fecha de la clase que se mueve, o fecha efectiva de la evaluación al momento de solicitar (dato histórico).';


--
-- Name: solicitud_reprogramacion_id_solicitud_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.solicitud_reprogramacion ALTER COLUMN id_solicitud ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.solicitud_reprogramacion_id_solicitud_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: tarifa_periodo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tarifa_periodo (
    id_tarifa bigint NOT NULL,
    id_periodo bigint NOT NULL,
    costo_matricula numeric(10,2) NOT NULL,
    costo_credito_mensual numeric(10,2) NOT NULL,
    cantidad_mensualidades smallint NOT NULL,
    CONSTRAINT ck_tarifa_credito CHECK ((costo_credito_mensual > (0)::numeric)),
    CONSTRAINT ck_tarifa_cuotas CHECK (((cantidad_mensualidades >= 1) AND (cantidad_mensualidades <= 12))),
    CONSTRAINT ck_tarifa_matricula CHECK ((costo_matricula >= (0)::numeric))
);


--
-- Name: tarifa_periodo_id_tarifa_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.tarifa_periodo ALTER COLUMN id_tarifa ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.tarifa_periodo_id_tarifa_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: usuario; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usuario (
    id_usuario bigint NOT NULL,
    id_docente bigint,
    nombre_usuario character varying(50) NOT NULL,
    nombre_mostrar character varying(150) NOT NULL,
    password_hash character varying(255) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    creado_en timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ck_usuario_nombre_minusculas CHECK ((((nombre_usuario)::text = lower(TRIM(BOTH FROM nombre_usuario))) AND (length((nombre_usuario)::text) >= 4))),
    CONSTRAINT ck_usuario_password CHECK ((length((password_hash)::text) >= 50))
);


--
-- Name: TABLE usuario; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.usuario IS 'Usuarios del sistema: solo docentes (id_docente) y personal administrativo. Los estudiantes no tienen usuario.';


--
-- Name: usuario_id_usuario_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.usuario ALTER COLUMN id_usuario ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.usuario_id_usuario_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: usuario_rol; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.usuario_rol (
    id_usuario bigint NOT NULL,
    id_rol bigint NOT NULL
);


--
-- Name: v_costo_matricula; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_costo_matricula AS
SELECT
    NULL::bigint AS id_matricula,
    NULL::numeric(10,2) AS costo_matricula,
    NULL::numeric AS total_creditos,
    NULL::numeric(10,2) AS costo_credito_mensual,
    NULL::numeric AS costo_mensualidad,
    NULL::smallint AS cantidad_mensualidades,
    NULL::numeric AS costo_total_periodo;


--
-- Name: v_evaluacion_seccion; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_evaluacion_seccion AS
 SELECT e.id_evaluacion,
    e.id_seccion,
    e.id_evaluacion_curso,
    ec.codigo,
    ec.nombre,
    ec.peso_porcentaje,
    ec.semana,
    ec.sesion,
    public.fn_fecha_evaluacion(e.id_seccion, (ec.semana)::integer, (ec.sesion)::integer) AS fecha_programada,
    r.fecha_nueva AS fecha_reprogramada,
    r.motivo AS motivo_reprogramacion,
    COALESCE(r.fecha_nueva, public.fn_fecha_evaluacion(e.id_seccion, (ec.semana)::integer, (ec.sesion)::integer)) AS fecha_efectiva,
    (COALESCE(r.fecha_nueva, public.fn_fecha_evaluacion(e.id_seccion, (ec.semana)::integer, (ec.sesion)::integer)) + 7) AS fecha_limite_notas
   FROM ((public.evaluacion e
     JOIN public.evaluacion_curso ec ON ((ec.id_evaluacion_curso = e.id_evaluacion_curso)))
     LEFT JOIN LATERAL ( SELECT s.fecha_nueva,
            s.motivo
           FROM public.solicitud_reprogramacion s
          WHERE ((s.id_evaluacion = e.id_evaluacion) AND ((s.estado)::text = 'APROBADA'::text))
          ORDER BY s.resuelto_en DESC, s.id_solicitud DESC
         LIMIT 1) r ON (true));


--
-- Name: v_resultado_curso; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_resultado_curso AS
 SELECT dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion,
    count(e.id_evaluacion) AS evaluaciones,
    count(c.id_calificacion) AS calificaciones_registradas,
    sum(((c.nota * ec.peso_porcentaje) / (100)::numeric)) AS promedio_ponderado,
        CASE
            WHEN ((dm.estado)::text = 'RETIRADO'::text) THEN NULL::smallint
            WHEN (count(e.id_evaluacion) = 0) THEN NULL::smallint
            WHEN (count(e.id_evaluacion) <> count(c.id_calificacion)) THEN NULL::smallint
            WHEN (sum(ec.peso_porcentaje) <> (100)::numeric) THEN NULL::smallint
            ELSE (round(sum(((c.nota * ec.peso_porcentaje) / (100)::numeric)), 0))::smallint
        END AS nota_final,
        CASE
            WHEN ((dm.estado)::text = 'RETIRADO'::text) THEN 'RETIRADO'::text
            WHEN (count(e.id_evaluacion) = 0) THEN 'PENDIENTE'::text
            WHEN (count(e.id_evaluacion) <> count(c.id_calificacion)) THEN 'PENDIENTE'::text
            WHEN (sum(ec.peso_porcentaje) <> (100)::numeric) THEN 'PENDIENTE'::text
            WHEN (round(sum(((c.nota * ec.peso_porcentaje) / (100)::numeric)), 0) >= (14)::numeric) THEN 'APROBADO'::text
            ELSE 'DESAPROBADO'::text
        END AS resultado
   FROM (((public.detalle_matricula dm
     LEFT JOIN public.evaluacion e ON ((e.id_seccion = dm.id_seccion)))
     LEFT JOIN public.evaluacion_curso ec ON ((ec.id_evaluacion_curso = e.id_evaluacion_curso)))
     LEFT JOIN public.calificacion c ON (((c.id_detalle = dm.id_detalle) AND (c.id_evaluacion = e.id_evaluacion))))
  GROUP BY dm.id_detalle, dm.id_matricula, dm.id_seccion, dm.estado;


--
-- Name: v_resumen_asistencia; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_resumen_asistencia AS
 SELECT dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion,
    count(a.id_asistencia) AS total_clases,
    count(*) FILTER (WHERE (a.asistio = true)) AS asistencias,
    count(*) FILTER (WHERE (a.asistio = false)) AS faltas,
    round((((count(*) FILTER (WHERE (a.asistio = true)))::numeric / (NULLIF(count(a.id_asistencia), 0))::numeric) * (100)::numeric), 2) AS porcentaje_asistencia
   FROM ((public.detalle_matricula dm
     LEFT JOIN public.asistencia a ON ((a.id_detalle = dm.id_detalle)))
     LEFT JOIN public.sesion_clase sc ON (((sc.id_sesion = a.id_sesion) AND ((sc.estado)::text = 'CERRADA'::text))))
  GROUP BY dm.id_detalle, dm.id_matricula, dm.id_seccion;


--
-- Name: v_solicitud_reprogramacion; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_solicitud_reprogramacion AS
 SELECT s.id_solicitud,
    s.tipo,
    sec.id_seccion,
    sec.codigo AS codigo_seccion,
    sec.id_periodo,
    c.codigo AS codigo_curso,
    c.nombre AS nombre_curso,
    d.id_docente,
    (((d.apellidos)::text || ', '::text) || (d.nombres)::text) AS docente,
    ec.codigo AS codigo_evaluacion,
    ec.nombre AS nombre_evaluacion,
    sh.dia_semana,
    sh.hora_inicio AS hora_inicio_original,
    sh.hora_fin AS hora_fin_original,
    s.fecha_original,
    s.fecha_nueva,
    s.hora_inicio_nueva,
    s.hora_fin_nueva,
    s.motivo,
    s.estado,
    s.solicitado_por AS id_solicitante,
    us.nombre_mostrar AS solicitante,
    s.solicitado_en,
    ur.nombre_mostrar AS resolutor,
    s.resuelto_en,
    s.comentario_resolucion
   FROM (((((((((public.solicitud_reprogramacion s
     LEFT JOIN public.evaluacion e ON ((e.id_evaluacion = s.id_evaluacion)))
     LEFT JOIN public.evaluacion_curso ec ON ((ec.id_evaluacion_curso = e.id_evaluacion_curso)))
     LEFT JOIN public.seccion_horario sh ON ((sh.id_horario = s.id_horario)))
     JOIN public.seccion sec ON ((sec.id_seccion = COALESCE(e.id_seccion, sh.id_seccion))))
     JOIN public.plan_curso pc ON ((pc.id_plan_curso = sec.id_plan_curso)))
     JOIN public.curso c ON ((c.id_curso = pc.id_curso)))
     JOIN public.docente d ON ((d.id_docente = sec.id_docente)))
     JOIN public.usuario us ON ((us.id_usuario = s.solicitado_por)))
     LEFT JOIN public.usuario ur ON ((ur.id_usuario = s.resuelto_por)));


--
-- Name: asistencia pk_asistencia; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT pk_asistencia PRIMARY KEY (id_asistencia);


--
-- Name: calificacion pk_calificacion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion
    ADD CONSTRAINT pk_calificacion PRIMARY KEY (id_calificacion);


--
-- Name: calificacion_auditoria pk_calificacion_auditoria; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_auditoria
    ADD CONSTRAINT pk_calificacion_auditoria PRIMARY KEY (id_auditoria);


--
-- Name: carrera pk_carrera; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.carrera
    ADD CONSTRAINT pk_carrera PRIMARY KEY (id_carrera);


--
-- Name: curso pk_curso; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curso
    ADD CONSTRAINT pk_curso PRIMARY KEY (id_curso);


--
-- Name: detalle_matricula pk_detalle_matricula; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.detalle_matricula
    ADD CONSTRAINT pk_detalle_matricula PRIMARY KEY (id_detalle);


--
-- Name: docente pk_docente; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente
    ADD CONSTRAINT pk_docente PRIMARY KEY (id_docente);


--
-- Name: estudiante pk_estudiante; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT pk_estudiante PRIMARY KEY (id_estudiante);


--
-- Name: estudiante_plan pk_estudiante_plan; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante_plan
    ADD CONSTRAINT pk_estudiante_plan PRIMARY KEY (id_estudiante_plan);


--
-- Name: evaluacion pk_evaluacion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT pk_evaluacion PRIMARY KEY (id_evaluacion);


--
-- Name: evaluacion_curso pk_evaluacion_curso; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion_curso
    ADD CONSTRAINT pk_evaluacion_curso PRIMARY KEY (id_evaluacion_curso);


--
-- Name: matricula pk_matricula; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT pk_matricula PRIMARY KEY (id_matricula);


--
-- Name: pago pk_pago; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pago
    ADD CONSTRAINT pk_pago PRIMARY KEY (id_pago);


--
-- Name: periodo_academico pk_periodo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.periodo_academico
    ADD CONSTRAINT pk_periodo PRIMARY KEY (id_periodo);


--
-- Name: plan_curso pk_plan_curso; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_curso
    ADD CONSTRAINT pk_plan_curso PRIMARY KEY (id_plan_curso);


--
-- Name: plan_curso_prerrequisito pk_plan_curso_prerrequisito; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_curso_prerrequisito
    ADD CONSTRAINT pk_plan_curso_prerrequisito PRIMARY KEY (id_plan_curso, id_plan_curso_requisito);


--
-- Name: plan_estudio pk_plan_estudio; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_estudio
    ADD CONSTRAINT pk_plan_estudio PRIMARY KEY (id_plan);


--
-- Name: rol pk_rol; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol
    ADD CONSTRAINT pk_rol PRIMARY KEY (id_rol);


--
-- Name: seccion pk_seccion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion
    ADD CONSTRAINT pk_seccion PRIMARY KEY (id_seccion);


--
-- Name: seccion_docente_historial pk_seccion_docente_historial; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion_docente_historial
    ADD CONSTRAINT pk_seccion_docente_historial PRIMARY KEY (id_historial);


--
-- Name: seccion_horario pk_seccion_horario; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion_horario
    ADD CONSTRAINT pk_seccion_horario PRIMARY KEY (id_horario);


--
-- Name: sesion_clase pk_sesion_clase; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT pk_sesion_clase PRIMARY KEY (id_sesion);


--
-- Name: solicitud_reprogramacion pk_solicitud_reprogramacion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solicitud_reprogramacion
    ADD CONSTRAINT pk_solicitud_reprogramacion PRIMARY KEY (id_solicitud);


--
-- Name: tarifa_periodo pk_tarifa_periodo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tarifa_periodo
    ADD CONSTRAINT pk_tarifa_periodo PRIMARY KEY (id_tarifa);


--
-- Name: usuario pk_usuario; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT pk_usuario PRIMARY KEY (id_usuario);


--
-- Name: usuario_rol pk_usuario_rol; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario_rol
    ADD CONSTRAINT pk_usuario_rol PRIMARY KEY (id_usuario, id_rol);


--
-- Name: asistencia uq_asistencia; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT uq_asistencia UNIQUE (id_sesion, id_detalle);


--
-- Name: calificacion uq_calificacion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion
    ADD CONSTRAINT uq_calificacion UNIQUE (id_detalle, id_evaluacion);


--
-- Name: carrera uq_carrera_codigo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.carrera
    ADD CONSTRAINT uq_carrera_codigo UNIQUE (codigo);


--
-- Name: curso uq_curso_codigo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curso
    ADD CONSTRAINT uq_curso_codigo UNIQUE (codigo);


--
-- Name: detalle_matricula uq_detalle_matricula; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.detalle_matricula
    ADD CONSTRAINT uq_detalle_matricula UNIQUE (id_matricula, id_seccion);


--
-- Name: docente uq_docente_codigo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente
    ADD CONSTRAINT uq_docente_codigo UNIQUE (codigo);


--
-- Name: docente uq_docente_documento; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.docente
    ADD CONSTRAINT uq_docente_documento UNIQUE (tipo_documento, numero_documento);


--
-- Name: estudiante uq_estudiante_codigo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT uq_estudiante_codigo UNIQUE (codigo);


--
-- Name: estudiante uq_estudiante_documento; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante
    ADD CONSTRAINT uq_estudiante_documento UNIQUE (tipo_documento, numero_documento);


--
-- Name: estudiante_plan uq_estudiante_plan; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante_plan
    ADD CONSTRAINT uq_estudiante_plan UNIQUE (id_estudiante, id_plan);


--
-- Name: evaluacion uq_evaluacion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT uq_evaluacion UNIQUE (id_seccion, id_evaluacion_curso);


--
-- Name: evaluacion_curso uq_evaluacion_curso; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion_curso
    ADD CONSTRAINT uq_evaluacion_curso UNIQUE (id_plan_curso, id_periodo, codigo);


--
-- Name: seccion_horario uq_horario; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion_horario
    ADD CONSTRAINT uq_horario UNIQUE (id_seccion, dia_semana, hora_inicio);


--
-- Name: matricula uq_matricula; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT uq_matricula UNIQUE (id_estudiante_plan, id_periodo);


--
-- Name: periodo_academico uq_periodo_codigo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.periodo_academico
    ADD CONSTRAINT uq_periodo_codigo UNIQUE (codigo);


--
-- Name: plan_estudio uq_plan_codigo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_estudio
    ADD CONSTRAINT uq_plan_codigo UNIQUE (codigo);


--
-- Name: plan_curso uq_plan_curso; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_curso
    ADD CONSTRAINT uq_plan_curso UNIQUE (id_plan, id_curso);


--
-- Name: rol uq_rol_codigo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rol
    ADD CONSTRAINT uq_rol_codigo UNIQUE (codigo);


--
-- Name: seccion uq_seccion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion
    ADD CONSTRAINT uq_seccion UNIQUE (id_plan_curso, id_periodo, codigo);


--
-- Name: sesion_clase uq_sesion; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT uq_sesion UNIQUE (id_seccion, id_horario, fecha);


--
-- Name: tarifa_periodo uq_tarifa_periodo; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tarifa_periodo
    ADD CONSTRAINT uq_tarifa_periodo UNIQUE (id_periodo);


--
-- Name: usuario uq_usuario_docente; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT uq_usuario_docente UNIQUE (id_docente);


--
-- Name: usuario uq_usuario_nombre; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT uq_usuario_nombre UNIQUE (nombre_usuario);


--
-- Name: ix_asistencia_detalle; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_asistencia_detalle ON public.asistencia USING btree (id_detalle);


--
-- Name: ix_auditoria_calificacion; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_auditoria_calificacion ON public.calificacion_auditoria USING btree (id_calificacion);


--
-- Name: ix_calificacion_detalle; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_calificacion_detalle ON public.calificacion USING btree (id_detalle);


--
-- Name: ix_detalle_seccion; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_detalle_seccion ON public.detalle_matricula USING btree (id_seccion);


--
-- Name: ix_estudiante_apellidos; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_estudiante_apellidos ON public.estudiante USING btree (apellidos);


--
-- Name: ix_estudiante_plan_estudiante; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_estudiante_plan_estudiante ON public.estudiante_plan USING btree (id_estudiante);


--
-- Name: ix_evaluacion_evaluacion_curso; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_evaluacion_evaluacion_curso ON public.evaluacion USING btree (id_evaluacion_curso);


--
-- Name: ix_evaluacion_seccion; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_evaluacion_seccion ON public.evaluacion USING btree (id_seccion);


--
-- Name: ix_historial_seccion; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_historial_seccion ON public.seccion_docente_historial USING btree (id_seccion);


--
-- Name: ix_horario_seccion; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_horario_seccion ON public.seccion_horario USING btree (id_seccion);


--
-- Name: ix_matricula_estudiante; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_matricula_estudiante ON public.matricula USING btree (id_estudiante_plan);


--
-- Name: ix_matricula_periodo; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_matricula_periodo ON public.matricula USING btree (id_periodo);


--
-- Name: ix_pago_matricula; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_pago_matricula ON public.pago USING btree (id_matricula);


--
-- Name: ix_plan_curso_curso; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_plan_curso_curso ON public.plan_curso USING btree (id_curso);


--
-- Name: ix_plan_curso_plan; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_plan_curso_plan ON public.plan_curso USING btree (id_plan);


--
-- Name: ix_seccion_docente; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_seccion_docente ON public.seccion USING btree (id_docente);


--
-- Name: ix_seccion_periodo; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_seccion_periodo ON public.seccion USING btree (id_periodo);


--
-- Name: ix_sesion_seccion; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_sesion_seccion ON public.sesion_clase USING btree (id_seccion);


--
-- Name: ix_solicitud_estado; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_solicitud_estado ON public.solicitud_reprogramacion USING btree (estado);


--
-- Name: ix_solicitud_horario_fecha_nueva; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_solicitud_horario_fecha_nueva ON public.solicitud_reprogramacion USING btree (id_horario, fecha_nueva);


--
-- Name: uq_solicitud_clase_aprobada; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_solicitud_clase_aprobada ON public.solicitud_reprogramacion USING btree (id_horario, fecha_original) WHERE (((estado)::text = 'APROBADA'::text) AND ((tipo)::text = 'CLASE'::text));


--
-- Name: uq_solicitud_pendiente_clase; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_solicitud_pendiente_clase ON public.solicitud_reprogramacion USING btree (id_horario, fecha_original) WHERE (((estado)::text = 'PENDIENTE'::text) AND ((tipo)::text = 'CLASE'::text));


--
-- Name: uq_solicitud_pendiente_evaluacion; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_solicitud_pendiente_evaluacion ON public.solicitud_reprogramacion USING btree (id_evaluacion) WHERE (((estado)::text = 'PENDIENTE'::text) AND ((tipo)::text = 'EVALUACION'::text));


--
-- Name: v_costo_matricula _RETURN; Type: RULE; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_costo_matricula AS
 SELECT m.id_matricula,
    tp.costo_matricula,
    sum(pc.creditos) AS total_creditos,
    tp.costo_credito_mensual,
    round((sum(pc.creditos) * tp.costo_credito_mensual), 2) AS costo_mensualidad,
    tp.cantidad_mensualidades,
    round((tp.costo_matricula + ((sum(pc.creditos) * tp.costo_credito_mensual) * (tp.cantidad_mensualidades)::numeric)), 2) AS costo_total_periodo
   FROM ((((public.matricula m
     JOIN public.tarifa_periodo tp ON ((tp.id_periodo = m.id_periodo)))
     JOIN public.detalle_matricula dm ON (((dm.id_matricula = m.id_matricula) AND ((dm.estado)::text = ANY ((ARRAY['INSCRITO'::character varying, 'RETIRADO'::character varying])::text[])))))
     JOIN public.seccion s ON ((s.id_seccion = dm.id_seccion)))
     JOIN public.plan_curso pc ON ((pc.id_plan_curso = s.id_plan_curso)))
  GROUP BY m.id_matricula, tp.id_tarifa;


--
-- Name: seccion trg_asignar_evaluaciones_seccion; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_asignar_evaluaciones_seccion AFTER INSERT ON public.seccion FOR EACH ROW EXECUTE FUNCTION public.fn_asignar_evaluaciones_seccion();


--
-- Name: calificacion trg_auditar_calificacion; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_auditar_calificacion AFTER INSERT OR UPDATE OF nota ON public.calificacion FOR EACH ROW EXECUTE FUNCTION public.fn_auditar_calificacion();


--
-- Name: periodo_academico trg_cerrar_periodo; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_cerrar_periodo AFTER UPDATE OF estado ON public.periodo_academico FOR EACH ROW EXECUTE FUNCTION public.fn_cerrar_periodo();


--
-- Name: evaluacion_curso trg_propagar_evaluacion_curso; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_propagar_evaluacion_curso AFTER INSERT ON public.evaluacion_curso FOR EACH ROW EXECUTE FUNCTION public.fn_propagar_evaluacion_curso();


--
-- Name: seccion_horario trg_proteger_horario_seccion; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_proteger_horario_seccion BEFORE INSERT OR DELETE OR UPDATE ON public.seccion_horario FOR EACH ROW EXECUTE FUNCTION public.fn_proteger_horario_seccion();


--
-- Name: seccion trg_validar_cambio_docente; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_cambio_docente BEFORE UPDATE OF id_docente ON public.seccion FOR EACH ROW EXECUTE FUNCTION public.fn_validar_cambio_docente();


--
-- Name: evaluacion_curso trg_validar_eliminar_evaluacion_curso; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_eliminar_evaluacion_curso BEFORE DELETE ON public.evaluacion_curso FOR EACH ROW EXECUTE FUNCTION public.fn_validar_eliminar_evaluacion_curso();


--
-- Name: evaluacion_curso trg_validar_evaluacion_curso; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_evaluacion_curso BEFORE INSERT OR UPDATE ON public.evaluacion_curso FOR EACH ROW EXECUTE FUNCTION public.fn_validar_evaluacion_curso();


--
-- Name: evaluacion trg_validar_evaluacion_seccion; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_evaluacion_seccion BEFORE INSERT OR UPDATE OF id_seccion, id_evaluacion_curso ON public.evaluacion FOR EACH ROW EXECUTE FUNCTION public.fn_validar_evaluacion_seccion();


--
-- Name: detalle_matricula trg_validar_inscripcion; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_inscripcion BEFORE INSERT OR UPDATE OF id_matricula, id_seccion, estado ON public.detalle_matricula FOR EACH ROW EXECUTE FUNCTION public.fn_validar_inscripcion();


--
-- Name: matricula trg_validar_matricula; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_matricula BEFORE INSERT OR UPDATE OF estado, fecha_matricula ON public.matricula FOR EACH ROW EXECUTE FUNCTION public.fn_validar_matricula();


--
-- Name: calificacion trg_validar_plazo_calificacion; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_plazo_calificacion BEFORE INSERT OR UPDATE OF nota ON public.calificacion FOR EACH ROW EXECUTE FUNCTION public.fn_validar_plazo_calificacion();


--
-- Name: plan_curso_prerrequisito trg_validar_prerrequisito; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_prerrequisito BEFORE INSERT OR UPDATE ON public.plan_curso_prerrequisito FOR EACH ROW EXECUTE FUNCTION public.fn_validar_prerrequisito();


--
-- Name: solicitud_reprogramacion trg_validar_resolucion_solicitud; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_resolucion_solicitud BEFORE UPDATE ON public.solicitud_reprogramacion FOR EACH ROW EXECUTE FUNCTION public.fn_validar_resolucion_solicitud();


--
-- Name: solicitud_reprogramacion trg_validar_solicitud_reprogramacion; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_solicitud_reprogramacion BEFORE INSERT ON public.solicitud_reprogramacion FOR EACH ROW EXECUTE FUNCTION public.fn_validar_solicitud_reprogramacion();


--
-- Name: usuario trg_validar_usuario_docente; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_usuario_docente BEFORE UPDATE OF id_docente ON public.usuario FOR EACH ROW EXECUTE FUNCTION public.fn_validar_usuario_docente();


--
-- Name: usuario_rol trg_validar_usuario_rol; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER trg_validar_usuario_rol BEFORE INSERT OR UPDATE ON public.usuario_rol FOR EACH ROW EXECUTE FUNCTION public.fn_validar_usuario_rol();


--
-- Name: seccion validar_apertura_seccion; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER validar_apertura_seccion BEFORE UPDATE OF estado ON public.seccion FOR EACH ROW EXECUTE FUNCTION public.fn_validar_apertura_seccion();


--
-- Name: asistencia fk_asistencia_detalle; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT fk_asistencia_detalle FOREIGN KEY (id_detalle) REFERENCES public.detalle_matricula(id_detalle) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: asistencia fk_asistencia_sesion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.asistencia
    ADD CONSTRAINT fk_asistencia_sesion FOREIGN KEY (id_sesion) REFERENCES public.sesion_clase(id_sesion) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: calificacion_auditoria fk_auditoria_calificacion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_auditoria
    ADD CONSTRAINT fk_auditoria_calificacion FOREIGN KEY (id_calificacion) REFERENCES public.calificacion(id_calificacion) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: calificacion_auditoria fk_auditoria_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion_auditoria
    ADD CONSTRAINT fk_auditoria_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: calificacion fk_calificacion_detalle; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion
    ADD CONSTRAINT fk_calificacion_detalle FOREIGN KEY (id_detalle) REFERENCES public.detalle_matricula(id_detalle) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: calificacion fk_calificacion_evaluacion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion
    ADD CONSTRAINT fk_calificacion_evaluacion FOREIGN KEY (id_evaluacion) REFERENCES public.evaluacion(id_evaluacion) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: calificacion fk_calificacion_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.calificacion
    ADD CONSTRAINT fk_calificacion_usuario FOREIGN KEY (registrado_por) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: detalle_matricula fk_detalle_matricula; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.detalle_matricula
    ADD CONSTRAINT fk_detalle_matricula FOREIGN KEY (id_matricula) REFERENCES public.matricula(id_matricula) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: detalle_matricula fk_detalle_seccion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.detalle_matricula
    ADD CONSTRAINT fk_detalle_seccion FOREIGN KEY (id_seccion) REFERENCES public.seccion(id_seccion) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: estudiante_plan fk_estudiante_plan_estudiante; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante_plan
    ADD CONSTRAINT fk_estudiante_plan_estudiante FOREIGN KEY (id_estudiante) REFERENCES public.estudiante(id_estudiante) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: estudiante_plan fk_estudiante_plan_plan; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.estudiante_plan
    ADD CONSTRAINT fk_estudiante_plan_plan FOREIGN KEY (id_plan) REFERENCES public.plan_estudio(id_plan) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: evaluacion_curso fk_evaluacion_curso_periodo; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion_curso
    ADD CONSTRAINT fk_evaluacion_curso_periodo FOREIGN KEY (id_periodo) REFERENCES public.periodo_academico(id_periodo) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: evaluacion_curso fk_evaluacion_curso_plan_curso; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion_curso
    ADD CONSTRAINT fk_evaluacion_curso_plan_curso FOREIGN KEY (id_plan_curso) REFERENCES public.plan_curso(id_plan_curso) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: evaluacion fk_evaluacion_evaluacion_curso; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT fk_evaluacion_evaluacion_curso FOREIGN KEY (id_evaluacion_curso) REFERENCES public.evaluacion_curso(id_evaluacion_curso) ON UPDATE RESTRICT ON DELETE CASCADE;


--
-- Name: evaluacion fk_evaluacion_seccion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.evaluacion
    ADD CONSTRAINT fk_evaluacion_seccion FOREIGN KEY (id_seccion) REFERENCES public.seccion(id_seccion) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: seccion_docente_historial fk_historial_docente_anterior; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion_docente_historial
    ADD CONSTRAINT fk_historial_docente_anterior FOREIGN KEY (id_docente_anterior) REFERENCES public.docente(id_docente) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: seccion_docente_historial fk_historial_docente_nuevo; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion_docente_historial
    ADD CONSTRAINT fk_historial_docente_nuevo FOREIGN KEY (id_docente_nuevo) REFERENCES public.docente(id_docente) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: seccion_docente_historial fk_historial_seccion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion_docente_historial
    ADD CONSTRAINT fk_historial_seccion FOREIGN KEY (id_seccion) REFERENCES public.seccion(id_seccion) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: seccion_docente_historial fk_historial_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion_docente_historial
    ADD CONSTRAINT fk_historial_usuario FOREIGN KEY (cambiado_por) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: seccion_horario fk_horario_seccion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion_horario
    ADD CONSTRAINT fk_horario_seccion FOREIGN KEY (id_seccion) REFERENCES public.seccion(id_seccion) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: matricula fk_matricula_estudiante_plan; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT fk_matricula_estudiante_plan FOREIGN KEY (id_estudiante_plan) REFERENCES public.estudiante_plan(id_estudiante_plan) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: matricula fk_matricula_periodo; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT fk_matricula_periodo FOREIGN KEY (id_periodo) REFERENCES public.periodo_academico(id_periodo) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: matricula fk_matricula_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.matricula
    ADD CONSTRAINT fk_matricula_usuario FOREIGN KEY (registrado_por) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: pago fk_pago_matricula; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pago
    ADD CONSTRAINT fk_pago_matricula FOREIGN KEY (id_matricula) REFERENCES public.matricula(id_matricula) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: pago fk_pago_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pago
    ADD CONSTRAINT fk_pago_usuario FOREIGN KEY (registrado_por) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: plan_estudio fk_plan_carrera; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_estudio
    ADD CONSTRAINT fk_plan_carrera FOREIGN KEY (id_carrera) REFERENCES public.carrera(id_carrera) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: plan_curso fk_plan_curso_curso; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_curso
    ADD CONSTRAINT fk_plan_curso_curso FOREIGN KEY (id_curso) REFERENCES public.curso(id_curso) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: plan_curso fk_plan_curso_plan; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_curso
    ADD CONSTRAINT fk_plan_curso_plan FOREIGN KEY (id_plan) REFERENCES public.plan_estudio(id_plan) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: plan_curso_prerrequisito fk_prerrequisito_curso; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_curso_prerrequisito
    ADD CONSTRAINT fk_prerrequisito_curso FOREIGN KEY (id_plan_curso) REFERENCES public.plan_curso(id_plan_curso) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: plan_curso_prerrequisito fk_prerrequisito_requisito; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_curso_prerrequisito
    ADD CONSTRAINT fk_prerrequisito_requisito FOREIGN KEY (id_plan_curso_requisito) REFERENCES public.plan_curso(id_plan_curso) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: seccion fk_seccion_docente; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion
    ADD CONSTRAINT fk_seccion_docente FOREIGN KEY (id_docente) REFERENCES public.docente(id_docente) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: seccion fk_seccion_periodo; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion
    ADD CONSTRAINT fk_seccion_periodo FOREIGN KEY (id_periodo) REFERENCES public.periodo_academico(id_periodo) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: seccion fk_seccion_plan_curso; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seccion
    ADD CONSTRAINT fk_seccion_plan_curso FOREIGN KEY (id_plan_curso) REFERENCES public.plan_curso(id_plan_curso) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: sesion_clase fk_sesion_horario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT fk_sesion_horario FOREIGN KEY (id_horario) REFERENCES public.seccion_horario(id_horario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: sesion_clase fk_sesion_seccion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT fk_sesion_seccion FOREIGN KEY (id_seccion) REFERENCES public.seccion(id_seccion) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: sesion_clase fk_sesion_usuario_abre; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT fk_sesion_usuario_abre FOREIGN KEY (abierta_por) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: sesion_clase fk_sesion_usuario_cierra; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sesion_clase
    ADD CONSTRAINT fk_sesion_usuario_cierra FOREIGN KEY (cerrada_por) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: solicitud_reprogramacion fk_solicitud_evaluacion; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solicitud_reprogramacion
    ADD CONSTRAINT fk_solicitud_evaluacion FOREIGN KEY (id_evaluacion) REFERENCES public.evaluacion(id_evaluacion) ON UPDATE RESTRICT ON DELETE CASCADE;


--
-- Name: solicitud_reprogramacion fk_solicitud_horario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solicitud_reprogramacion
    ADD CONSTRAINT fk_solicitud_horario FOREIGN KEY (id_horario) REFERENCES public.seccion_horario(id_horario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: solicitud_reprogramacion fk_solicitud_resolutor; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solicitud_reprogramacion
    ADD CONSTRAINT fk_solicitud_resolutor FOREIGN KEY (resuelto_por) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: solicitud_reprogramacion fk_solicitud_solicitante; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solicitud_reprogramacion
    ADD CONSTRAINT fk_solicitud_solicitante FOREIGN KEY (solicitado_por) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: tarifa_periodo fk_tarifa_periodo; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tarifa_periodo
    ADD CONSTRAINT fk_tarifa_periodo FOREIGN KEY (id_periodo) REFERENCES public.periodo_academico(id_periodo) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: usuario fk_usuario_docente; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario
    ADD CONSTRAINT fk_usuario_docente FOREIGN KEY (id_docente) REFERENCES public.docente(id_docente) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: usuario_rol fk_usuario_rol_rol; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario_rol
    ADD CONSTRAINT fk_usuario_rol_rol FOREIGN KEY (id_rol) REFERENCES public.rol(id_rol) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- Name: usuario_rol fk_usuario_rol_usuario; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.usuario_rol
    ADD CONSTRAINT fk_usuario_rol_usuario FOREIGN KEY (id_usuario) REFERENCES public.usuario(id_usuario) ON UPDATE RESTRICT ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

COMMIT;
