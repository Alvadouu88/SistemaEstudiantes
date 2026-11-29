-- =========================================================
-- MIGRACIÓN 03: COHERENCIA DE LA MATRÍCULA
--
-- * Prerrequisitos: solo cuenta un curso aprobado en un periodo que
--   empezó antes que el de la matrícula (antes valía cualquier otro
--   periodo, incluso uno posterior).
-- * Normalización: se quita el estado MATRICULA del periodo. Era
--   redundante con inicio_matricula / fin_matricula y la aplicación
--   pasa de PLANIFICADO a EN_CURSO. Estados: PLANIFICADO, EN_CURSO,
--   CERRADO.
-- * Normalización: se quita el estado CERRADA de la matrícula. Era
--   redundante con el periodo CERRADO (una matrícula de un periodo
--   cerrado ya no se modifica). Estados: REGISTRADA, CONFIRMADA,
--   ANULADA.
--
-- Orden: basededatosuniversidad.sql -> migracion_01 -> migracion_02
--        -> migracion_03 -> inserts.sql
-- =========================================================

BEGIN;

-- =========================================================
-- 1. PRERREQUISITOS APROBADOS EN PERIODOS ANTERIORES
-- =========================================================

CREATE OR REPLACE FUNCTION fn_validar_inscripcion()
RETURNS TRIGGER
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


-- =========================================================
-- 2. PERIODO: SIN ESTADO MATRICULA
-- =========================================================

UPDATE periodo_academico
SET estado = 'PLANIFICADO'
WHERE estado = 'MATRICULA';

ALTER TABLE periodo_academico
    DROP CONSTRAINT ck_periodo_estado,
    ADD CONSTRAINT ck_periodo_estado
        CHECK (estado IN ('PLANIFICADO', 'EN_CURSO', 'CERRADO'));


-- =========================================================
-- 3. MATRÍCULA: SIN ESTADO CERRADA
-- =========================================================

UPDATE matricula
SET estado = 'CONFIRMADA'
WHERE estado = 'CERRADA';

ALTER TABLE matricula
    DROP CONSTRAINT ck_matricula_estado,
    ADD CONSTRAINT ck_matricula_estado
        CHECK (estado IN ('REGISTRADA', 'CONFIRMADA', 'ANULADA'));

COMMIT;
