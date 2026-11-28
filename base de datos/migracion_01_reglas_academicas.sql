-- =========================================================
-- MIGRACIÓN 01: REGLAS ACADÉMICAS
--
-- * Evaluaciones definidas por curso (plan_curso) y periodo,
--   con semana (1-18) y sesión (1-2), jaladas a las secciones.
-- * Reprogramación de evaluaciones por sección.
-- * Clonación del esquema de evaluaciones entre periodos.
-- * Créditos, horas y sesiones obligatorios en plan_curso.
-- * Prerrequisitos entre cursos.
-- * Horarios de sección inmutables.
-- * Matrícula: cupo, cruce de horarios y prerrequisitos.
-- * El retiro conserva el cobro; los pagos no bloquean nada.
-- * Plazo de 7 días para notas (admin con motivo y auditoría).
-- * Promedio sin redondear notas parciales.
-- * Historial de cambio de docente.
-- * Usuarios solo para docentes y personal administrativo.
--
-- Orden de ejecución:
--   1. basededatosuniversidad.sql
--   2. migracion_01_reglas_academicas.sql   <- este archivo
--   3. inserts.sql (datos de prueba)
-- =========================================================

BEGIN;

-- =========================================================
-- 1. MALLA CURRICULAR: CRÉDITOS, HORAS Y SESIONES OBLIGATORIOS
-- =========================================================

UPDATE plan_curso
SET
    creditos = COALESCE(creditos, 4),
    horas_semanales = COALESCE(horas_semanales, 4),
    cantidad_sesiones = COALESCE(cantidad_sesiones, 2)
WHERE creditos IS NULL
   OR horas_semanales IS NULL
   OR cantidad_sesiones IS NULL;

ALTER TABLE plan_curso
    DROP CONSTRAINT ck_plan_curso_configuracion,
    DROP CONSTRAINT ck_plan_curso_creditos,
    DROP CONSTRAINT ck_plan_curso_horas,
    DROP CONSTRAINT ck_plan_curso_sesiones;

ALTER TABLE plan_curso
    ALTER COLUMN creditos SET NOT NULL,
    ALTER COLUMN horas_semanales SET NOT NULL,
    ALTER COLUMN cantidad_sesiones SET NOT NULL;

ALTER TABLE plan_curso
    ADD CONSTRAINT ck_plan_curso_creditos
        CHECK (creditos > 0),

    ADD CONSTRAINT ck_plan_curso_horas
        CHECK (horas_semanales > 0),

    ADD CONSTRAINT ck_plan_curso_sesiones
        CHECK (cantidad_sesiones IN (1, 2));


-- =========================================================
-- 2. PRERREQUISITOS
-- =========================================================

CREATE TABLE plan_curso_prerrequisito (
    id_plan_curso BIGINT NOT NULL,
    id_plan_curso_requisito BIGINT NOT NULL,

    CONSTRAINT pk_plan_curso_prerrequisito
        PRIMARY KEY (id_plan_curso, id_plan_curso_requisito),

    CONSTRAINT fk_prerrequisito_curso
        FOREIGN KEY (id_plan_curso)
        REFERENCES plan_curso(id_plan_curso)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_prerrequisito_requisito
        FOREIGN KEY (id_plan_curso_requisito)
        REFERENCES plan_curso(id_plan_curso)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT ck_prerrequisito_distinto
        CHECK (id_plan_curso <> id_plan_curso_requisito)
);

CREATE OR REPLACE FUNCTION fn_validar_prerrequisito()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_prerrequisito
BEFORE INSERT OR UPDATE
ON plan_curso_prerrequisito
FOR EACH ROW
EXECUTE FUNCTION fn_validar_prerrequisito();


-- =========================================================
-- 3. ESQUEMA DE EVALUACIONES POR CURSO Y PERIODO
-- =========================================================

CREATE TABLE evaluacion_curso (
    id_evaluacion_curso BIGINT GENERATED ALWAYS AS IDENTITY,
    id_plan_curso BIGINT NOT NULL,
    id_periodo BIGINT NOT NULL,
    codigo VARCHAR(20) NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    peso_porcentaje NUMERIC(5,2) NOT NULL,
    semana SMALLINT NOT NULL,
    sesion SMALLINT NOT NULL,

    CONSTRAINT pk_evaluacion_curso
        PRIMARY KEY (id_evaluacion_curso),

    CONSTRAINT fk_evaluacion_curso_plan_curso
        FOREIGN KEY (id_plan_curso)
        REFERENCES plan_curso(id_plan_curso)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_evaluacion_curso_periodo
        FOREIGN KEY (id_periodo)
        REFERENCES periodo_academico(id_periodo)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_evaluacion_curso
        UNIQUE (id_plan_curso, id_periodo, codigo),

    CONSTRAINT ck_evaluacion_curso_peso
        CHECK (
            peso_porcentaje > 0
            AND peso_porcentaje <= 100
        ),

    CONSTRAINT ck_evaluacion_curso_semana
        CHECK (semana BETWEEN 1 AND 18),

    CONSTRAINT ck_evaluacion_curso_sesion
        CHECK (sesion IN (1, 2))
);

COMMENT ON TABLE evaluacion_curso IS
'Esquema de evaluaciones de un curso del plan en un periodo. Se replica automáticamente en cada sección.';

COMMENT ON COLUMN evaluacion_curso.sesion IS
'1 = primer horario de la sección en la semana, 2 = segundo horario';

CREATE OR REPLACE FUNCTION fn_validar_evaluacion_curso()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_sesiones SMALLINT;
    v_estado_periodo VARCHAR(20);
    v_suma NUMERIC(7,2);
BEGIN
    SELECT cantidad_sesiones INTO v_sesiones
    FROM plan_curso
    WHERE id_plan_curso = NEW.id_plan_curso;

    IF NEW.sesion > v_sesiones THEN
        RAISE EXCEPTION
            'El curso tiene % sesión(es) por semana; no existe la sesión %.',
            v_sesiones,
            NEW.sesion;
    END IF;

    SELECT estado INTO v_estado_periodo
    FROM periodo_academico
    WHERE id_periodo = NEW.id_periodo;

    IF v_estado_periodo = 'CERRADO' THEN
        RAISE EXCEPTION
            'No se puede modificar el esquema de evaluaciones de un periodo cerrado.';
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

CREATE TRIGGER trg_validar_evaluacion_curso
BEFORE INSERT OR UPDATE
ON evaluacion_curso
FOR EACH ROW
EXECUTE FUNCTION fn_validar_evaluacion_curso();


-- =========================================================
-- 4. EVALUACIONES DE SECCIÓN (INSTANCIAS DEL ESQUEMA)
-- =========================================================

-- La vista depende de evaluacion.peso_porcentaje; se recrea más abajo.
DROP VIEW v_resultado_curso;

ALTER TABLE evaluacion
    ADD COLUMN id_evaluacion_curso BIGINT;

-- Pasar las evaluaciones actuales al esquema por curso y periodo.
INSERT INTO evaluacion_curso (
    id_plan_curso,
    id_periodo,
    codigo,
    nombre,
    peso_porcentaje,
    semana,
    sesion
)
SELECT DISTINCT ON (s.id_plan_curso, s.id_periodo, e.codigo)
    s.id_plan_curso,
    s.id_periodo,
    e.codigo,
    e.nombre,
    e.peso_porcentaje,
    CASE e.codigo
        WHEN 'PC1' THEN 4
        WHEN 'EP' THEN 8
        WHEN 'PC2' THEN 12
        WHEN 'EF' THEN 16
        ELSE 1
    END,
    1
FROM evaluacion e
INNER JOIN seccion s
    ON s.id_seccion = e.id_seccion
ORDER BY s.id_plan_curso, s.id_periodo, e.codigo, e.id_evaluacion;

UPDATE evaluacion e
SET id_evaluacion_curso = ec.id_evaluacion_curso
FROM seccion s, evaluacion_curso ec
WHERE s.id_seccion = e.id_seccion
  AND ec.id_plan_curso = s.id_plan_curso
  AND ec.id_periodo = s.id_periodo
  AND ec.codigo = e.codigo;

ALTER TABLE evaluacion
    DROP CONSTRAINT uq_evaluacion,
    DROP CONSTRAINT ck_evaluacion_peso,
    DROP COLUMN codigo,
    DROP COLUMN nombre,
    DROP COLUMN peso_porcentaje;

ALTER TABLE evaluacion
    ALTER COLUMN id_evaluacion_curso SET NOT NULL,
    ADD COLUMN fecha_reprogramada DATE,
    ADD COLUMN motivo_reprogramacion VARCHAR(250),
    ADD COLUMN reprogramado_por BIGINT,
    ADD COLUMN reprogramado_en TIMESTAMPTZ;

ALTER TABLE evaluacion
    ADD CONSTRAINT fk_evaluacion_evaluacion_curso
        FOREIGN KEY (id_evaluacion_curso)
        REFERENCES evaluacion_curso(id_evaluacion_curso)
        ON UPDATE RESTRICT
        ON DELETE CASCADE,

    ADD CONSTRAINT fk_evaluacion_reprogramado_por
        FOREIGN KEY (reprogramado_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    ADD CONSTRAINT uq_evaluacion
        UNIQUE (id_seccion, id_evaluacion_curso),

    ADD CONSTRAINT ck_evaluacion_reprogramacion
        CHECK (
            (
                fecha_reprogramada IS NULL
                AND motivo_reprogramacion IS NULL
                AND reprogramado_por IS NULL
                AND reprogramado_en IS NULL
            )
            OR
            (
                fecha_reprogramada IS NOT NULL
                AND COALESCE(length(trim(motivo_reprogramacion)), 0) > 0
                AND reprogramado_por IS NOT NULL
                AND reprogramado_en IS NOT NULL
            )
        );

CREATE INDEX ix_evaluacion_evaluacion_curso
ON evaluacion(id_evaluacion_curso);

-- La evaluación de la sección debe corresponder al esquema
-- de su mismo curso y periodo.
CREATE OR REPLACE FUNCTION fn_validar_evaluacion_seccion()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_evaluacion_seccion
BEFORE INSERT OR UPDATE OF id_seccion, id_evaluacion_curso
ON evaluacion
FOR EACH ROW
EXECUTE FUNCTION fn_validar_evaluacion_seccion();

-- Nueva evaluación en el esquema -> se agrega a todas las secciones.
CREATE OR REPLACE FUNCTION fn_propagar_evaluacion_curso()
RETURNS TRIGGER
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

CREATE TRIGGER trg_propagar_evaluacion_curso
AFTER INSERT
ON evaluacion_curso
FOR EACH ROW
EXECUTE FUNCTION fn_propagar_evaluacion_curso();

-- Nueva sección -> recibe el esquema vigente de su curso y periodo.
CREATE OR REPLACE FUNCTION fn_asignar_evaluaciones_seccion()
RETURNS TRIGGER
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

CREATE TRIGGER trg_asignar_evaluaciones_seccion
AFTER INSERT
ON seccion
FOR EACH ROW
EXECUTE FUNCTION fn_asignar_evaluaciones_seccion();

-- Eliminar del esquema solo si ninguna sección tiene notas.
CREATE OR REPLACE FUNCTION fn_validar_eliminar_evaluacion_curso()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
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

CREATE TRIGGER trg_validar_eliminar_evaluacion_curso
BEFORE DELETE
ON evaluacion_curso
FOR EACH ROW
EXECUTE FUNCTION fn_validar_eliminar_evaluacion_curso();


-- =========================================================
-- 5. FECHA DE LA EVALUACIÓN SEGÚN LOS HORARIOS
-- =========================================================
-- Semana 1 = semana (lunes a domingo) que contiene la fecha de
-- inicio del periodo. La sesión N es el N-ésimo horario de la
-- sección ordenado por día y hora.

CREATE OR REPLACE FUNCTION fn_fecha_evaluacion(
    p_id_seccion BIGINT,
    p_semana INTEGER,
    p_sesion INTEGER
)
RETURNS DATE
LANGUAGE sql
STABLE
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

CREATE VIEW v_evaluacion_seccion AS
SELECT
    e.id_evaluacion,
    e.id_seccion,
    e.id_evaluacion_curso,
    ec.codigo,
    ec.nombre,
    ec.peso_porcentaje,
    ec.semana,
    ec.sesion,
    fn_fecha_evaluacion(e.id_seccion, ec.semana, ec.sesion) AS fecha_programada,
    e.fecha_reprogramada,
    e.motivo_reprogramacion,
    COALESCE(
        e.fecha_reprogramada,
        fn_fecha_evaluacion(e.id_seccion, ec.semana, ec.sesion)
    ) AS fecha_efectiva,
    COALESCE(
        e.fecha_reprogramada,
        fn_fecha_evaluacion(e.id_seccion, ec.semana, ec.sesion)
    ) + 7 AS fecha_limite_notas
FROM evaluacion e
INNER JOIN evaluacion_curso ec
    ON ec.id_evaluacion_curso = e.id_evaluacion_curso;


-- =========================================================
-- 6. CLONAR EL ESQUEMA DE EVALUACIONES ENTRE PERIODOS
-- =========================================================

CREATE OR REPLACE FUNCTION fn_clonar_esquema_evaluacion(
    p_id_plan_curso BIGINT,
    p_periodo_origen BIGINT,
    p_periodo_destino BIGINT
)
RETURNS INTEGER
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

-- Clona el esquema de todos los cursos de un plan que aún no
-- tengan evaluaciones en el periodo destino. Devuelve los cursos clonados.
CREATE OR REPLACE FUNCTION fn_clonar_esquema_plan(
    p_id_plan BIGINT,
    p_periodo_origen BIGINT,
    p_periodo_destino BIGINT
)
RETURNS INTEGER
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


-- =========================================================
-- 7. APERTURA DE SECCIÓN: HORARIO Y ESQUEMA COMPLETO
-- =========================================================

CREATE OR REPLACE FUNCTION fn_validar_apertura_seccion()
RETURNS TRIGGER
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


-- =========================================================
-- 8. HORARIOS INMUTABLES
-- =========================================================
-- Los horarios se registran mientras la sección está en BORRADOR
-- y no se pueden editar ni eliminar después.

CREATE OR REPLACE FUNCTION fn_proteger_horario_seccion()
RETURNS TRIGGER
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

CREATE TRIGGER trg_proteger_horario_seccion
BEFORE INSERT OR UPDATE OR DELETE
ON seccion_horario
FOR EACH ROW
EXECUTE FUNCTION fn_proteger_horario_seccion();


-- =========================================================
-- 9. CALIFICACIONES: PLAZO, MOTIVO Y AUDITORÍA
-- =========================================================

ALTER TABLE calificacion
    ADD COLUMN motivo_cambio VARCHAR(250);

CREATE TABLE calificacion_auditoria (
    id_auditoria BIGINT GENERATED ALWAYS AS IDENTITY,
    id_calificacion BIGINT NOT NULL,
    nota_anterior NUMERIC(4,2),
    nota_nueva NUMERIC(4,2) NOT NULL,
    id_usuario BIGINT NOT NULL,
    motivo VARCHAR(250),
    fuera_de_plazo BOOLEAN NOT NULL,
    registrado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_calificacion_auditoria
        PRIMARY KEY (id_auditoria),

    CONSTRAINT fk_auditoria_calificacion
        FOREIGN KEY (id_calificacion)
        REFERENCES calificacion(id_calificacion)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_auditoria_usuario
        FOREIGN KEY (id_usuario)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT ck_auditoria_motivo
        CHECK (
            fuera_de_plazo = FALSE
            OR COALESCE(length(trim(motivo)), 0) > 0
        )
);

CREATE INDEX ix_auditoria_calificacion
ON calificacion_auditoria(id_calificacion);

CREATE OR REPLACE FUNCTION fn_es_administrador(p_id_usuario BIGINT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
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

-- Se puede registrar o editar desde la fecha de la evaluación
-- hasta 7 días después. Fuera de ese plazo solo un administrador,
-- indicando el motivo.
CREATE OR REPLACE FUNCTION fn_validar_plazo_calificacion()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_plazo_calificacion
BEFORE INSERT OR UPDATE OF nota
ON calificacion
FOR EACH ROW
EXECUTE FUNCTION fn_validar_plazo_calificacion();

CREATE OR REPLACE FUNCTION fn_auditar_calificacion()
RETURNS TRIGGER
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

CREATE TRIGGER trg_auditar_calificacion
AFTER INSERT OR UPDATE OF nota
ON calificacion
FOR EACH ROW
EXECUTE FUNCTION fn_auditar_calificacion();


-- =========================================================
-- 10. RESULTADO DEL CURSO: SIN REDONDEAR NOTAS PARCIALES
-- =========================================================
-- Se promedia con decimales y se redondea solo la nota final
-- (ROUND en NUMERIC redondea 0.5 hacia arriba: 13.5 -> 14).

CREATE VIEW v_resultado_curso AS
SELECT
    dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion,

    COUNT(e.id_evaluacion) AS evaluaciones,

    COUNT(c.id_calificacion) AS calificaciones_registradas,

    SUM(
        c.nota
        * ec.peso_porcentaje
        / 100
    ) AS promedio_ponderado,

    CASE
        WHEN dm.estado = 'RETIRADO'
            THEN NULL

        WHEN COUNT(e.id_evaluacion) = 0
            THEN NULL

        WHEN COUNT(e.id_evaluacion)
             <> COUNT(c.id_calificacion)
            THEN NULL

        WHEN SUM(ec.peso_porcentaje) <> 100
            THEN NULL

        ELSE ROUND(
            SUM(
                c.nota
                * ec.peso_porcentaje
                / 100
            ),
            0
        )::SMALLINT
    END AS nota_final,

    CASE
        WHEN dm.estado = 'RETIRADO'
            THEN 'RETIRADO'

        WHEN COUNT(e.id_evaluacion) = 0
            THEN 'PENDIENTE'

        WHEN COUNT(e.id_evaluacion)
             <> COUNT(c.id_calificacion)
            THEN 'PENDIENTE'

        WHEN SUM(ec.peso_porcentaje) <> 100
            THEN 'PENDIENTE'

        WHEN ROUND(
            SUM(
                c.nota
                * ec.peso_porcentaje
                / 100
            ),
            0
        ) >= 14
            THEN 'APROBADO'

        ELSE 'DESAPROBADO'
    END AS resultado

FROM detalle_matricula dm

LEFT JOIN evaluacion e
    ON e.id_seccion = dm.id_seccion

LEFT JOIN evaluacion_curso ec
    ON ec.id_evaluacion_curso = e.id_evaluacion_curso

LEFT JOIN calificacion c
    ON c.id_detalle = dm.id_detalle
   AND c.id_evaluacion = e.id_evaluacion

GROUP BY
    dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion,
    dm.estado;


-- =========================================================
-- 11. MATRÍCULA: RETIRO, CUPO, CRUCES Y PRERREQUISITOS
-- =========================================================

ALTER TABLE detalle_matricula
    ADD COLUMN fecha_retiro DATE;

ALTER TABLE detalle_matricula
    ADD CONSTRAINT ck_detalle_retiro
        CHECK (
            (estado = 'INSCRITO' AND fecha_retiro IS NULL)
            OR
            (estado = 'RETIRADO' AND fecha_retiro IS NOT NULL)
        );

DROP TRIGGER IF EXISTS trg_validar_curso_repetido_matricula
ON detalle_matricula;

DROP FUNCTION IF EXISTS fn_validar_curso_repetido_matricula();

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

    -- Prerrequisitos aprobados en periodos anteriores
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
          INNER JOIN detalle_matricula dm2
              ON dm2.id_matricula = m2.id_matricula
          INNER JOIN seccion s2
              ON s2.id_seccion = dm2.id_seccion
          INNER JOIN v_resultado_curso r
              ON r.id_detalle = dm2.id_detalle
          WHERE m2.id_estudiante_plan = v_estudiante_plan
            AND m2.id_periodo <> v_periodo_matricula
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

CREATE TRIGGER trg_validar_inscripcion
BEFORE INSERT OR UPDATE OF id_matricula, id_seccion, estado
ON detalle_matricula
FOR EACH ROW
EXECUTE FUNCTION fn_validar_inscripcion();

-- El retiro conserva el cobro: los cursos retirados siguen sumando.
CREATE OR REPLACE VIEW v_costo_matricula AS
SELECT
    m.id_matricula,
    tp.costo_matricula,
    SUM(pc.creditos) AS total_creditos,
    tp.costo_credito_mensual,

    ROUND(
        SUM(pc.creditos)
        * tp.costo_credito_mensual,
        2
    ) AS costo_mensualidad,

    tp.cantidad_mensualidades,

    ROUND(
        tp.costo_matricula
        +
        (
            SUM(pc.creditos)
            * tp.costo_credito_mensual
            * tp.cantidad_mensualidades
        ),
        2
    ) AS costo_total_periodo

FROM matricula m

INNER JOIN tarifa_periodo tp
    ON tp.id_periodo = m.id_periodo

INNER JOIN detalle_matricula dm
    ON dm.id_matricula = m.id_matricula
   AND dm.estado IN ('INSCRITO', 'RETIRADO')

INNER JOIN seccion s
    ON s.id_seccion = dm.id_seccion

INNER JOIN plan_curso pc
    ON pc.id_plan_curso = s.id_plan_curso

GROUP BY
    m.id_matricula,
    tp.id_tarifa;


-- =========================================================
-- 12. LOS PAGOS NO BLOQUEAN LA ASISTENCIA
-- =========================================================

COMMENT ON TABLE pago IS
'Pagos de la matrícula. Ninguna regla académica depende de los pagos: no bloquean matrícula, asistencia ni calificaciones.';

CREATE OR REPLACE FUNCTION fn_abrir_asistencia(
    p_id_seccion BIGINT,
    p_id_horario BIGINT,
    p_fecha DATE,
    p_tema VARCHAR(250),
    p_id_usuario BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_sesion BIGINT;
    v_id_docente BIGINT;
    v_dia_semana SMALLINT;
    v_fecha_inicio DATE;
    v_fecha_fin DATE;
    v_estado_periodo VARCHAR(20);
BEGIN
    -- Validar que el usuario esté activo y asociado
    -- a un docente.
    SELECT u.id_docente
    INTO v_id_docente
    FROM usuario u
    INNER JOIN docente d
        ON d.id_docente = u.id_docente
    WHERE u.id_usuario = p_id_usuario
      AND u.activo = TRUE
      AND d.activo = TRUE;

    IF NOT FOUND OR v_id_docente IS NULL THEN
        RAISE EXCEPTION
            'El usuario no pertenece a un docente activo.';
    END IF;

    -- La sección debe estar abierta y asignada al docente.
    IF NOT EXISTS (
        SELECT 1
        FROM seccion s
        WHERE s.id_seccion = p_id_seccion
          AND s.id_docente = v_id_docente
          AND s.estado = 'ABIERTA'
    ) THEN
        RAISE EXCEPTION
            'La sección no está abierta o no pertenece al docente.';
    END IF;

    SELECT
        p.fecha_inicio,
        p.fecha_fin,
        p.estado
    INTO
        v_fecha_inicio,
        v_fecha_fin,
        v_estado_periodo
    FROM seccion s
    INNER JOIN periodo_academico p
        ON p.id_periodo = s.id_periodo
    WHERE s.id_seccion = p_id_seccion;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No se encontró el periodo académico de la sección.';
    END IF;

    IF v_estado_periodo <> 'EN_CURSO' THEN
        RAISE EXCEPTION
            'El periodo académico no está en curso.';
    END IF;

    IF p_fecha IS NULL
       OR p_fecha < v_fecha_inicio
       OR p_fecha > v_fecha_fin THEN
        RAISE EXCEPTION
            'La fecha de la sesión está fuera del periodo académico.';
    END IF;

    SELECT sh.dia_semana
    INTO v_dia_semana
    FROM seccion_horario sh
    WHERE sh.id_horario = p_id_horario
      AND sh.id_seccion = p_id_seccion;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El horario no pertenece a la sección.';
    END IF;

    IF EXTRACT(ISODOW FROM p_fecha) <> v_dia_semana THEN
        RAISE EXCEPTION
            'La fecha seleccionada no corresponde al día del horario.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM sesion_clase sc
        WHERE sc.id_seccion = p_id_seccion
          AND sc.id_horario = p_id_horario
          AND sc.fecha = p_fecha
    ) THEN
        RAISE EXCEPTION
            'Ya existe una sesión para esta sección, horario y fecha.';
    END IF;

    INSERT INTO sesion_clase (
        id_seccion,
        id_horario,
        fecha,
        tema,
        abierta_por
    )
    VALUES (
        p_id_seccion,
        p_id_horario,
        p_fecha,
        p_tema,
        p_id_usuario
    )
    RETURNING id_sesion
    INTO v_id_sesion;

    -- Registrar como presentes a los estudiantes inscritos.
    -- Los pagos no bloquean la asistencia: solo se excluyen
    -- las matrículas anuladas.
    INSERT INTO asistencia (
        id_sesion,
        id_detalle,
        asistio
    )
    SELECT
        v_id_sesion,
        dm.id_detalle,
        TRUE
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


-- =========================================================
-- 13. CAMBIO DE DOCENTE DE UNA SECCIÓN
-- =========================================================
-- Una sección tiene un solo docente (seccion.id_docente) y se
-- puede cambiar en cualquier momento salvo si está cancelada.

CREATE TABLE seccion_docente_historial (
    id_historial BIGINT GENERATED ALWAYS AS IDENTITY,
    id_seccion BIGINT NOT NULL,
    id_docente_anterior BIGINT NOT NULL,
    id_docente_nuevo BIGINT NOT NULL,
    motivo VARCHAR(250) NOT NULL,
    cambiado_por BIGINT NOT NULL,
    cambiado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_seccion_docente_historial
        PRIMARY KEY (id_historial),

    CONSTRAINT fk_historial_seccion
        FOREIGN KEY (id_seccion)
        REFERENCES seccion(id_seccion)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_historial_docente_anterior
        FOREIGN KEY (id_docente_anterior)
        REFERENCES docente(id_docente)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_historial_docente_nuevo
        FOREIGN KEY (id_docente_nuevo)
        REFERENCES docente(id_docente)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_historial_usuario
        FOREIGN KEY (cambiado_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT ck_historial_docentes
        CHECK (id_docente_anterior <> id_docente_nuevo),

    CONSTRAINT ck_historial_motivo
        CHECK (length(trim(motivo)) > 0)
);

CREATE INDEX ix_historial_seccion
ON seccion_docente_historial(id_seccion);

CREATE OR REPLACE FUNCTION fn_validar_cambio_docente()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_cambio_docente
BEFORE UPDATE OF id_docente
ON seccion
FOR EACH ROW
EXECUTE FUNCTION fn_validar_cambio_docente();


-- =========================================================
-- 14. USUARIOS SOLO PARA DOCENTES Y PERSONAL ADMINISTRATIVO
-- =========================================================

COMMENT ON TABLE usuario IS
'Usuarios del sistema: solo docentes (id_docente) y personal administrativo. Los estudiantes no tienen usuario.';

CREATE OR REPLACE FUNCTION fn_validar_usuario_rol()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_usuario_rol
BEFORE INSERT OR UPDATE
ON usuario_rol
FOR EACH ROW
EXECUTE FUNCTION fn_validar_usuario_rol();

CREATE OR REPLACE FUNCTION fn_validar_usuario_docente()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_usuario_docente
BEFORE UPDATE OF id_docente
ON usuario
FOR EACH ROW
EXECUTE FUNCTION fn_validar_usuario_docente();

COMMIT;
