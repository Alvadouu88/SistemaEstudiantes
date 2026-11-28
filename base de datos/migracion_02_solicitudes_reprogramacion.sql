-- =========================================================
-- MIGRACIÓN 02: SOLICITUDES DE REPROGRAMACIÓN
--
-- * Las evaluaciones del curso solo se crean, modifican o eliminan
--   en periodos PLANIFICADO.
-- * El docente ya no reprograma directamente: solicita reprogramar
--   una CLASE (nueva fecha y horas) o una EVALUACIÓN (nueva fecha)
--   y un administrador aprueba o rechaza.
-- * Normalización: la fecha reprogramada de una evaluación deja de
--   guardarse en `evaluacion` (sería redundante con la solicitud);
--   se toma de la solicitud APROBADA más reciente. La sección de la
--   solicitud no se guarda: se deduce de la evaluación o del horario.
-- * La asistencia se puede abrir en la nueva fecha de una clase
--   reprogramada y no en la fecha original.
--
-- Orden: basededatosuniversidad.sql -> migracion_01 -> migracion_02 -> inserts.sql
-- =========================================================

BEGIN;

-- =========================================================
-- 1. EVALUACIONES SOLO EN PERIODOS PLANIFICADOS
-- =========================================================

CREATE OR REPLACE FUNCTION fn_validar_evaluacion_curso()
RETURNS TRIGGER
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

CREATE OR REPLACE FUNCTION fn_validar_eliminar_evaluacion_curso()
RETURNS TRIGGER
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


-- =========================================================
-- 2. SOLICITUDES DE REPROGRAMACIÓN
-- =========================================================

CREATE TABLE solicitud_reprogramacion (
    id_solicitud BIGINT GENERATED ALWAYS AS IDENTITY,
    tipo VARCHAR(20) NOT NULL,
    id_evaluacion BIGINT,
    id_horario BIGINT,
    fecha_original DATE NOT NULL,
    fecha_nueva DATE NOT NULL,
    hora_inicio_nueva TIME,
    hora_fin_nueva TIME,
    motivo VARCHAR(250) NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE',
    solicitado_por BIGINT NOT NULL,
    solicitado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resuelto_por BIGINT,
    resuelto_en TIMESTAMPTZ,
    comentario_resolucion VARCHAR(250),

    CONSTRAINT pk_solicitud_reprogramacion
        PRIMARY KEY (id_solicitud),

    CONSTRAINT fk_solicitud_evaluacion
        FOREIGN KEY (id_evaluacion)
        REFERENCES evaluacion(id_evaluacion)
        ON UPDATE RESTRICT
        ON DELETE CASCADE,

    CONSTRAINT fk_solicitud_horario
        FOREIGN KEY (id_horario)
        REFERENCES seccion_horario(id_horario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_solicitud_solicitante
        FOREIGN KEY (solicitado_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_solicitud_resolutor
        FOREIGN KEY (resuelto_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT ck_solicitud_tipo
        CHECK (tipo IN ('CLASE', 'EVALUACION')),

    -- Cada tipo usa sus propias columnas
    CONSTRAINT ck_solicitud_datos_tipo
        CHECK (
            (
                tipo = 'EVALUACION'
                AND id_evaluacion IS NOT NULL
                AND id_horario IS NULL
                AND hora_inicio_nueva IS NULL
                AND hora_fin_nueva IS NULL
            )
            OR
            (
                tipo = 'CLASE'
                AND id_horario IS NOT NULL
                AND id_evaluacion IS NULL
                AND hora_inicio_nueva IS NOT NULL
                AND hora_fin_nueva > hora_inicio_nueva
            )
        ),

    CONSTRAINT ck_solicitud_motivo
        CHECK (length(trim(motivo)) > 0),

    CONSTRAINT ck_solicitud_estado
        CHECK (estado IN ('PENDIENTE', 'APROBADA', 'RECHAZADA')),

    CONSTRAINT ck_solicitud_resolucion
        CHECK (
            (
                estado = 'PENDIENTE'
                AND resuelto_por IS NULL
                AND resuelto_en IS NULL
                AND comentario_resolucion IS NULL
            )
            OR
            (
                estado = 'APROBADA'
                AND resuelto_por IS NOT NULL
                AND resuelto_en IS NOT NULL
            )
            OR
            (
                estado = 'RECHAZADA'
                AND resuelto_por IS NOT NULL
                AND resuelto_en IS NOT NULL
                AND COALESCE(length(trim(comentario_resolucion)), 0) > 0
            )
        )
);

COMMENT ON TABLE solicitud_reprogramacion IS
'Solicitudes del docente para reprogramar una clase (nueva fecha y horas) o una evaluación (nueva fecha). Las resuelve un administrador.';

COMMENT ON COLUMN solicitud_reprogramacion.fecha_original IS
'Fecha de la clase que se mueve, o fecha efectiva de la evaluación al momento de solicitar (dato histórico).';

-- Una sola solicitud pendiente por evaluación y por clase
CREATE UNIQUE INDEX uq_solicitud_pendiente_evaluacion
ON solicitud_reprogramacion(id_evaluacion)
WHERE estado = 'PENDIENTE' AND tipo = 'EVALUACION';

CREATE UNIQUE INDEX uq_solicitud_pendiente_clase
ON solicitud_reprogramacion(id_horario, fecha_original)
WHERE estado = 'PENDIENTE' AND tipo = 'CLASE';

-- Una clase (horario + fecha) solo se puede mover una vez
CREATE UNIQUE INDEX uq_solicitud_clase_aprobada
ON solicitud_reprogramacion(id_horario, fecha_original)
WHERE estado = 'APROBADA' AND tipo = 'CLASE';

CREATE INDEX ix_solicitud_estado
ON solicitud_reprogramacion(estado);

CREATE INDEX ix_solicitud_horario_fecha_nueva
ON solicitud_reprogramacion(id_horario, fecha_nueva);


-- =========================================================
-- 3. PASAR LAS REPROGRAMACIONES DIRECTAS A SOLICITUDES APROBADAS
-- =========================================================

DROP VIEW v_evaluacion_seccion;

INSERT INTO solicitud_reprogramacion (
    tipo,
    id_evaluacion,
    fecha_original,
    fecha_nueva,
    motivo,
    estado,
    solicitado_por,
    solicitado_en,
    resuelto_por,
    resuelto_en,
    comentario_resolucion
)
SELECT
    'EVALUACION',
    e.id_evaluacion,
    fn_fecha_evaluacion(e.id_seccion, ec.semana, ec.sesion),
    e.fecha_reprogramada,
    e.motivo_reprogramacion,
    'APROBADA',
    e.reprogramado_por,
    e.reprogramado_en,
    e.reprogramado_por,
    e.reprogramado_en,
    'Reprogramación registrada antes de las solicitudes.'
FROM evaluacion e
INNER JOIN evaluacion_curso ec
    ON ec.id_evaluacion_curso = e.id_evaluacion_curso
WHERE e.fecha_reprogramada IS NOT NULL;

ALTER TABLE evaluacion
    DROP CONSTRAINT ck_evaluacion_reprogramacion,
    DROP CONSTRAINT fk_evaluacion_reprogramado_por,
    DROP COLUMN fecha_reprogramada,
    DROP COLUMN motivo_reprogramacion,
    DROP COLUMN reprogramado_por,
    DROP COLUMN reprogramado_en;

-- Fecha efectiva = fecha de la solicitud aprobada más reciente, o la calculada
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
    r.fecha_nueva AS fecha_reprogramada,
    r.motivo AS motivo_reprogramacion,
    COALESCE(r.fecha_nueva, fn_fecha_evaluacion(e.id_seccion, ec.semana, ec.sesion)) AS fecha_efectiva,
    COALESCE(r.fecha_nueva, fn_fecha_evaluacion(e.id_seccion, ec.semana, ec.sesion)) + 7 AS fecha_limite_notas
FROM evaluacion e
INNER JOIN evaluacion_curso ec
    ON ec.id_evaluacion_curso = e.id_evaluacion_curso
LEFT JOIN LATERAL (
    SELECT s.fecha_nueva, s.motivo
    FROM solicitud_reprogramacion s
    WHERE s.id_evaluacion = e.id_evaluacion
      AND s.estado = 'APROBADA'
    ORDER BY s.resuelto_en DESC, s.id_solicitud DESC
    LIMIT 1
) r ON TRUE;


-- =========================================================
-- 4. VALIDAR LA SOLICITUD AL CREARLA
-- =========================================================

CREATE OR REPLACE FUNCTION fn_validar_solicitud_reprogramacion()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_solicitud_reprogramacion
BEFORE INSERT
ON solicitud_reprogramacion
FOR EACH ROW
EXECUTE FUNCTION fn_validar_solicitud_reprogramacion();


-- =========================================================
-- 5. VALIDAR LA RESOLUCIÓN (APROBAR / RECHAZAR)
-- =========================================================

CREATE OR REPLACE FUNCTION fn_validar_resolucion_solicitud()
RETURNS TRIGGER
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

CREATE TRIGGER trg_validar_resolucion_solicitud
BEFORE UPDATE
ON solicitud_reprogramacion
FOR EACH ROW
EXECUTE FUNCTION fn_validar_resolucion_solicitud();


-- =========================================================
-- 6. ASISTENCIA EN CLASES REPROGRAMADAS
-- =========================================================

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


-- =========================================================
-- 7. VISTA PARA LISTAR SOLICITUDES
-- =========================================================

CREATE VIEW v_solicitud_reprogramacion AS
SELECT
    s.id_solicitud,
    s.tipo,
    sec.id_seccion,
    sec.codigo AS codigo_seccion,
    sec.id_periodo,
    c.codigo AS codigo_curso,
    c.nombre AS nombre_curso,
    d.id_docente,
    d.apellidos || ', ' || d.nombres AS docente,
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
FROM solicitud_reprogramacion s
LEFT JOIN evaluacion e
    ON e.id_evaluacion = s.id_evaluacion
LEFT JOIN evaluacion_curso ec
    ON ec.id_evaluacion_curso = e.id_evaluacion_curso
LEFT JOIN seccion_horario sh
    ON sh.id_horario = s.id_horario
INNER JOIN seccion sec
    ON sec.id_seccion = COALESCE(e.id_seccion, sh.id_seccion)
INNER JOIN plan_curso pc
    ON pc.id_plan_curso = sec.id_plan_curso
INNER JOIN curso c
    ON c.id_curso = pc.id_curso
INNER JOIN docente d
    ON d.id_docente = sec.id_docente
INNER JOIN usuario us
    ON us.id_usuario = s.solicitado_por
LEFT JOIN usuario ur
    ON ur.id_usuario = s.resuelto_por;

COMMIT;
