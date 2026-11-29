-- =========================================================
-- MIGRACIÓN 04: CIERRE DEL PERIODO Y VENTANA DE MATRÍCULA
--
-- * Al cerrar un periodo se cierran sus secciones: las ABIERTA pasan a
--   CERRADA y las BORRADOR a CANCELADA. Un periodo cerrado no se reabre.
-- * Una matrícula solo se registra (o se reactiva si estaba anulada)
--   con fecha_matricula dentro de la ventana inicio_matricula–fin_matricula
--   y en un periodo que no está cerrado.
--   La inscripción de cursos también respeta esa ventana, pero como
--   depende de la fecha de hoy la valida la aplicación (MatriculaService):
--   así se pueden seguir cargando datos históricos (inserts.sql).
--
-- Orden: basededatosuniversidad.sql -> migracion_01 -> migracion_02
--        -> migracion_03 -> migracion_04 -> inserts.sql
-- =========================================================

BEGIN;

-- =========================================================
-- 1. CERRAR UN PERIODO CIERRA SUS SECCIONES
-- =========================================================

CREATE OR REPLACE FUNCTION fn_cerrar_periodo()
RETURNS TRIGGER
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

CREATE TRIGGER trg_cerrar_periodo
AFTER UPDATE OF estado
ON periodo_academico
FOR EACH ROW
EXECUTE FUNCTION fn_cerrar_periodo();

-- Periodos que ya estaban cerrados con secciones abiertas
UPDATE seccion s
SET estado = CASE s.estado WHEN 'BORRADOR' THEN 'CANCELADA' ELSE 'CERRADA' END
FROM periodo_academico p
WHERE p.id_periodo = s.id_periodo
  AND p.estado = 'CERRADO'
  AND s.estado IN ('ABIERTA', 'BORRADOR');


-- =========================================================
-- 2. VENTANA DE MATRÍCULA
-- =========================================================

CREATE OR REPLACE FUNCTION fn_validar_matricula()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_matricula
BEFORE INSERT OR UPDATE OF estado, fecha_matricula
ON matricula
FOR EACH ROW
EXECUTE FUNCTION fn_validar_matricula();

COMMIT;
