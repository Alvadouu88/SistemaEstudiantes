

-- =========================================================
-- 1. CARRERAS Y PLANES DE ESTUDIO
-- =========================================================
BEGIN;

CREATE TABLE carrera (
    id_carrera BIGINT GENERATED ALWAYS AS IDENTITY,
    codigo VARCHAR(20) NOT NULL,
    nombre VARCHAR(150) NOT NULL,
    activa BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_carrera
        PRIMARY KEY (id_carrera),

    CONSTRAINT uq_carrera_codigo
        UNIQUE (codigo)
);

CREATE TABLE plan_estudio (
    id_plan BIGINT GENERATED ALWAYS AS IDENTITY,
    id_carrera BIGINT NOT NULL,
    codigo VARCHAR(30) NOT NULL,
    nombre VARCHAR(150) NOT NULL,
    cantidad_ciclos SMALLINT NOT NULL DEFAULT 10,
    estado VARCHAR(20) NOT NULL DEFAULT 'BORRADOR',

    CONSTRAINT pk_plan_estudio
        PRIMARY KEY (id_plan),

    CONSTRAINT fk_plan_carrera
        FOREIGN KEY (id_carrera)
        REFERENCES carrera(id_carrera)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_plan_codigo
        UNIQUE (codigo),

    CONSTRAINT ck_plan_ciclos
        CHECK (cantidad_ciclos BETWEEN 1 AND 20),

    CONSTRAINT ck_plan_estado
        CHECK (
            estado IN (
                'BORRADOR',
                'VIGENTE',
                'INACTIVO'
            )
        )
);


-- =========================================================
-- 2. CURSOS
-- =========================================================

CREATE TABLE curso (
    id_curso BIGINT GENERATED ALWAYS AS IDENTITY,
    codigo VARCHAR(30) NOT NULL,
    nombre VARCHAR(150) NOT NULL,
    tipo VARCHAR(20) NOT NULL DEFAULT 'OBLIGATORIO',
    activo BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_curso
        PRIMARY KEY (id_curso),

    CONSTRAINT uq_curso_codigo
        UNIQUE (codigo),

    CONSTRAINT ck_curso_tipo
        CHECK (
            tipo IN (
                'OBLIGATORIO',
                'ELECTIVO'
            )
        )
);

CREATE TABLE plan_curso (
    id_plan_curso BIGINT GENERATED ALWAYS AS IDENTITY,
    id_plan BIGINT NOT NULL,
    id_curso BIGINT NOT NULL,
    ciclo SMALLINT NOT NULL,
    creditos NUMERIC(4,1),
    horas_semanales NUMERIC(4,1),
    cantidad_sesiones SMALLINT,

    CONSTRAINT pk_plan_curso
        PRIMARY KEY (id_plan_curso),

    CONSTRAINT fk_plan_curso_plan
        FOREIGN KEY (id_plan)
        REFERENCES plan_estudio(id_plan)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_plan_curso_curso
        FOREIGN KEY (id_curso)
        REFERENCES curso(id_curso)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_plan_curso
        UNIQUE (id_plan, id_curso),

    CONSTRAINT ck_plan_curso_ciclo
        CHECK (ciclo BETWEEN 1 AND 20),

    CONSTRAINT ck_plan_curso_creditos
        CHECK (
            creditos IS NULL
            OR creditos > 0
        ),

    CONSTRAINT ck_plan_curso_horas
        CHECK (
            horas_semanales IS NULL
            OR horas_semanales > 0
        ),

    CONSTRAINT ck_plan_curso_sesiones
        CHECK (
            cantidad_sesiones IS NULL
            OR cantidad_sesiones IN (1, 2)
        ),

    CONSTRAINT ck_plan_curso_configuracion
        CHECK (
            (
                creditos IS NULL
                AND horas_semanales IS NULL
                AND cantidad_sesiones IS NULL
            )
            OR
            (
                creditos IS NOT NULL
                AND horas_semanales IS NOT NULL
                AND cantidad_sesiones IS NOT NULL
            )
        )
);


-- =========================================================
-- 3. ESTUDIANTES
-- =========================================================

CREATE TABLE estudiante (
    id_estudiante BIGINT GENERATED ALWAYS AS IDENTITY,
    codigo VARCHAR(20) NOT NULL,
    tipo_documento VARCHAR(20) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    nombres VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    fecha_nacimiento DATE,
    correo VARCHAR(150),
    telefono VARCHAR(20),
    estado VARCHAR(20) NOT NULL DEFAULT 'ACTIVO',

    CONSTRAINT pk_estudiante
        PRIMARY KEY (id_estudiante),

    CONSTRAINT uq_estudiante_codigo
        UNIQUE (codigo),

    CONSTRAINT uq_estudiante_documento
        UNIQUE (tipo_documento, numero_documento),

    CONSTRAINT ck_estudiante_tipo_documento
        CHECK (
            tipo_documento IN (
                'DNI',
                'CE',
                'PASAPORTE',
                'OTRO'
            )
        ),

    CONSTRAINT ck_estudiante_dni
        CHECK (
            tipo_documento <> 'DNI'
            OR numero_documento ~ '^[0-9]{8}$'
        ),

    CONSTRAINT ck_estudiante_estado
        CHECK (
            estado IN (
                'ACTIVO',
                'INACTIVO',
                'EGRESADO',
                'RETIRADO'
            )
        ),

    CONSTRAINT ck_estudiante_correo
        CHECK (
            correo IS NULL
            OR correo ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
        )
);

CREATE TABLE estudiante_plan (
    id_estudiante_plan BIGINT GENERATED ALWAYS AS IDENTITY,
    id_estudiante BIGINT NOT NULL,
    id_plan BIGINT NOT NULL,
    fecha_ingreso DATE NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'ACTIVO',

    CONSTRAINT pk_estudiante_plan
        PRIMARY KEY (id_estudiante_plan),

    CONSTRAINT fk_estudiante_plan_estudiante
        FOREIGN KEY (id_estudiante)
        REFERENCES estudiante(id_estudiante)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_estudiante_plan_plan
        FOREIGN KEY (id_plan)
        REFERENCES plan_estudio(id_plan)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_estudiante_plan
        UNIQUE (id_estudiante, id_plan),

    CONSTRAINT ck_estudiante_plan_estado
        CHECK (
            estado IN (
                'ACTIVO',
                'FINALIZADO',
                'RETIRADO'
            )
        )
);


-- =========================================================
-- 4. DOCENTES
-- =========================================================

CREATE TABLE docente (
    id_docente BIGINT GENERATED ALWAYS AS IDENTITY,
    codigo VARCHAR(20) NOT NULL,
    tipo_documento VARCHAR(20) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    nombres VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    correo VARCHAR(150),
    telefono VARCHAR(20),
    activo BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_docente
        PRIMARY KEY (id_docente),

    CONSTRAINT uq_docente_codigo
        UNIQUE (codigo),

    CONSTRAINT uq_docente_documento
        UNIQUE (tipo_documento, numero_documento),

    CONSTRAINT ck_docente_tipo_documento
        CHECK (
            tipo_documento IN (
                'DNI',
                'CE',
                'PASAPORTE',
                'OTRO'
            )
        ),

    CONSTRAINT ck_docente_dni
        CHECK (
            tipo_documento <> 'DNI'
            OR numero_documento ~ '^[0-9]{8}$'
        ),

    CONSTRAINT ck_docente_correo
        CHECK (
            correo IS NULL
            OR correo ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
        )
);


-- =========================================================
-- 5. USUARIOS Y ROLES
-- =========================================================

CREATE TABLE usuario (
    id_usuario BIGINT GENERATED ALWAYS AS IDENTITY,
    id_docente BIGINT,
    nombre_usuario VARCHAR(50) NOT NULL,
    nombre_mostrar VARCHAR(150) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_usuario
        PRIMARY KEY (id_usuario),

    CONSTRAINT fk_usuario_docente
        FOREIGN KEY (id_docente)
        REFERENCES docente(id_docente)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_usuario_docente
        UNIQUE (id_docente),

    CONSTRAINT uq_usuario_nombre
        UNIQUE (nombre_usuario),

    CONSTRAINT ck_usuario_password
        CHECK (length(password_hash) >= 50)
);

CREATE TABLE rol (
    id_rol BIGINT GENERATED ALWAYS AS IDENTITY,
    codigo VARCHAR(30) NOT NULL,
    nombre VARCHAR(100) NOT NULL,

    CONSTRAINT pk_rol
        PRIMARY KEY (id_rol),

    CONSTRAINT uq_rol_codigo
        UNIQUE (codigo)
);

CREATE TABLE usuario_rol (
    id_usuario BIGINT NOT NULL,
    id_rol BIGINT NOT NULL,

    CONSTRAINT pk_usuario_rol
        PRIMARY KEY (id_usuario, id_rol),

    CONSTRAINT fk_usuario_rol_usuario
        FOREIGN KEY (id_usuario)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_usuario_rol_rol
        FOREIGN KEY (id_rol)
        REFERENCES rol(id_rol)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT
);


-- =========================================================
-- 6. PERIODOS ACADÉMICOS
-- =========================================================

CREATE TABLE periodo_academico (
    id_periodo BIGINT GENERATED ALWAYS AS IDENTITY,
    codigo VARCHAR(20) NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NOT NULL,
    inicio_matricula DATE NOT NULL,
    fin_matricula DATE NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'PLANIFICADO',

    CONSTRAINT pk_periodo
        PRIMARY KEY (id_periodo),

    CONSTRAINT uq_periodo_codigo
        UNIQUE (codigo),

    CONSTRAINT ck_periodo_fechas
        CHECK (fecha_fin >= fecha_inicio),

    CONSTRAINT ck_periodo_matricula
        CHECK (
            fin_matricula >= inicio_matricula
        ),

    CONSTRAINT ck_periodo_estado
        CHECK (
            estado IN (
                'PLANIFICADO',
                'MATRICULA',
                'EN_CURSO',
                'CERRADO'
            )
        )
);


-- =========================================================
-- 7. SECCIONES
-- =========================================================

CREATE TABLE seccion (
    id_seccion BIGINT GENERATED ALWAYS AS IDENTITY,
    id_plan_curso BIGINT NOT NULL,
    id_periodo BIGINT NOT NULL,
    id_docente BIGINT NOT NULL,
    codigo VARCHAR(20) NOT NULL,
    cupo SMALLINT NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'BORRADOR',

    CONSTRAINT pk_seccion
        PRIMARY KEY (id_seccion),

    CONSTRAINT fk_seccion_plan_curso
        FOREIGN KEY (id_plan_curso)
        REFERENCES plan_curso(id_plan_curso)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_seccion_periodo
        FOREIGN KEY (id_periodo)
        REFERENCES periodo_academico(id_periodo)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_seccion_docente
        FOREIGN KEY (id_docente)
        REFERENCES docente(id_docente)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_seccion
        UNIQUE (
            id_plan_curso,
            id_periodo,
            codigo
        ),

    CONSTRAINT ck_seccion_cupo
        CHECK (cupo > 0),

    CONSTRAINT ck_seccion_estado
        CHECK (
            estado IN (
                'BORRADOR',
                'ABIERTA',
                'CERRADA',
                'CANCELADA'
            )
        )
);


-- =========================================================
-- 8. HORARIOS DE LAS SECCIONES
-- =========================================================

CREATE TABLE seccion_horario (
    id_horario BIGINT GENERATED ALWAYS AS IDENTITY,
    id_seccion BIGINT NOT NULL,
    dia_semana SMALLINT NOT NULL,
    hora_inicio TIME NOT NULL,
    hora_fin TIME NOT NULL,
    aula VARCHAR(30),
    modalidad VARCHAR(20) NOT NULL DEFAULT 'PRESENCIAL',

    CONSTRAINT pk_seccion_horario
        PRIMARY KEY (id_horario),

    CONSTRAINT fk_horario_seccion
        FOREIGN KEY (id_seccion)
        REFERENCES seccion(id_seccion)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_horario
        UNIQUE (
            id_seccion,
            dia_semana,
            hora_inicio
        ),

    CONSTRAINT ck_horario_dia
        CHECK (dia_semana BETWEEN 1 AND 7),

    CONSTRAINT ck_horario_horas
        CHECK (hora_fin > hora_inicio),

    CONSTRAINT ck_horario_modalidad
        CHECK (
            modalidad IN (
                'PRESENCIAL',
                'VIRTUAL'
            )
        )
);

COMMENT ON COLUMN seccion_horario.dia_semana IS
'1 lunes, 2 martes, 3 miércoles, 4 jueves, 5 viernes, 6 sábado y 7 domingo';


-- =========================================================
-- 9. VALIDAR HORARIO ANTES DE ABRIR UNA SECCIÓN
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

        IF v_sesiones_requeridas IS NULL
           OR v_horas_requeridas IS NULL THEN
            RAISE EXCEPTION
                'El curso debe tener horas y sesiones configuradas.';
        END IF;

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
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER validar_apertura_seccion
BEFORE UPDATE OF estado
ON seccion
FOR EACH ROW
EXECUTE FUNCTION fn_validar_apertura_seccion();


-- =========================================================
-- 10. MATRÍCULAS
-- =========================================================

CREATE TABLE matricula (
    id_matricula BIGINT GENERATED ALWAYS AS IDENTITY,
    id_estudiante_plan BIGINT NOT NULL,
    id_periodo BIGINT NOT NULL,
    fecha_matricula DATE NOT NULL DEFAULT CURRENT_DATE,
    estado VARCHAR(20) NOT NULL DEFAULT 'REGISTRADA',
    registrado_por BIGINT NOT NULL,

    CONSTRAINT pk_matricula
        PRIMARY KEY (id_matricula),

    CONSTRAINT fk_matricula_estudiante_plan
        FOREIGN KEY (id_estudiante_plan)
        REFERENCES estudiante_plan(id_estudiante_plan)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_matricula_periodo
        FOREIGN KEY (id_periodo)
        REFERENCES periodo_academico(id_periodo)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_matricula_usuario
        FOREIGN KEY (registrado_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_matricula
        UNIQUE (id_estudiante_plan, id_periodo),

    CONSTRAINT ck_matricula_estado
        CHECK (
            estado IN (
                'REGISTRADA',
                'CONFIRMADA',
                'CERRADA',
                'ANULADA'
            )
        )
);

CREATE TABLE detalle_matricula (
    id_detalle BIGINT GENERATED ALWAYS AS IDENTITY,
    id_matricula BIGINT NOT NULL,
    id_seccion BIGINT NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'INSCRITO',

    CONSTRAINT pk_detalle_matricula
        PRIMARY KEY (id_detalle),

    CONSTRAINT fk_detalle_matricula
        FOREIGN KEY (id_matricula)
        REFERENCES matricula(id_matricula)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_detalle_seccion
        FOREIGN KEY (id_seccion)
        REFERENCES seccion(id_seccion)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_detalle_matricula
        UNIQUE (id_matricula, id_seccion),

    CONSTRAINT ck_detalle_estado
        CHECK (
            estado IN (
                'INSCRITO',
                'RETIRADO'
            )
        )
);


-- =========================================================
-- 11. EVALUACIONES
-- =========================================================

CREATE TABLE evaluacion (
    id_evaluacion BIGINT GENERATED ALWAYS AS IDENTITY,
    id_seccion BIGINT NOT NULL,
    codigo VARCHAR(20) NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    peso_porcentaje NUMERIC(5,2) NOT NULL,

    CONSTRAINT pk_evaluacion
        PRIMARY KEY (id_evaluacion),

    CONSTRAINT fk_evaluacion_seccion
        FOREIGN KEY (id_seccion)
        REFERENCES seccion(id_seccion)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_evaluacion
        UNIQUE (id_seccion, codigo),

    CONSTRAINT ck_evaluacion_peso
        CHECK (
            peso_porcentaje > 0
            AND peso_porcentaje <= 100
        )
);


-- =========================================================
-- 12. CALIFICACIONES
-- =========================================================

CREATE TABLE calificacion (
    id_calificacion BIGINT GENERATED ALWAYS AS IDENTITY,
    id_detalle BIGINT NOT NULL,
    id_evaluacion BIGINT NOT NULL,
    nota NUMERIC(4,2) NOT NULL,
    registrado_por BIGINT NOT NULL,
    registrado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_calificacion
        PRIMARY KEY (id_calificacion),

    CONSTRAINT fk_calificacion_detalle
        FOREIGN KEY (id_detalle)
        REFERENCES detalle_matricula(id_detalle)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_calificacion_evaluacion
        FOREIGN KEY (id_evaluacion)
        REFERENCES evaluacion(id_evaluacion)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_calificacion_usuario
        FOREIGN KEY (registrado_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_calificacion
        UNIQUE (id_detalle, id_evaluacion),

    CONSTRAINT ck_calificacion_nota
        CHECK (nota BETWEEN 0 AND 20)
);


-- =========================================================
-- 13. SESIONES Y ASISTENCIA
-- =========================================================

CREATE TABLE sesion_clase (
    id_sesion BIGINT GENERATED ALWAYS AS IDENTITY,
    id_seccion BIGINT NOT NULL,
    id_horario BIGINT NOT NULL,
    fecha DATE NOT NULL,
    tema VARCHAR(250),
    estado VARCHAR(20) NOT NULL DEFAULT 'ABIERTA',
    abierta_por BIGINT NOT NULL,
    abierta_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cerrada_por BIGINT,
    cerrada_en TIMESTAMPTZ,

    CONSTRAINT pk_sesion_clase
        PRIMARY KEY (id_sesion),

    CONSTRAINT fk_sesion_seccion
        FOREIGN KEY (id_seccion)
        REFERENCES seccion(id_seccion)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_sesion_horario
        FOREIGN KEY (id_horario)
        REFERENCES seccion_horario(id_horario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_sesion_usuario_abre
        FOREIGN KEY (abierta_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_sesion_usuario_cierra
        FOREIGN KEY (cerrada_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_sesion
        UNIQUE (
            id_seccion,
            id_horario,
            fecha
        ),

    CONSTRAINT ck_sesion_estado
        CHECK (estado IN ('ABIERTA', 'CERRADA')),

    CONSTRAINT ck_sesion_cierre
        CHECK (
            (
                estado = 'ABIERTA'
                AND cerrada_por IS NULL
                AND cerrada_en IS NULL
            )
            OR
            (
                estado = 'CERRADA'
                AND cerrada_por IS NOT NULL
                AND cerrada_en IS NOT NULL
            )
        )
);

CREATE TABLE asistencia (
    id_asistencia BIGINT GENERATED ALWAYS AS IDENTITY,
    id_sesion BIGINT NOT NULL,
    id_detalle BIGINT NOT NULL,
    asistio BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_asistencia
        PRIMARY KEY (id_asistencia),

    CONSTRAINT fk_asistencia_sesion
        FOREIGN KEY (id_sesion)
        REFERENCES sesion_clase(id_sesion)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_asistencia_detalle
        FOREIGN KEY (id_detalle)
        REFERENCES detalle_matricula(id_detalle)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_asistencia
        UNIQUE (id_sesion, id_detalle)
);


-- =========================================================
-- 14. ABRIR ASISTENCIA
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
BEGIN
    SELECT id_docente
    INTO v_id_docente
    FROM usuario
    WHERE id_usuario = p_id_usuario
      AND activo = TRUE;

    IF v_id_docente IS NULL THEN
        RAISE EXCEPTION
            'El usuario no pertenece a un docente activo.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM seccion
        WHERE id_seccion = p_id_seccion
          AND id_docente = v_id_docente
          AND estado = 'ABIERTA'
    ) THEN
        RAISE EXCEPTION
            'El docente no está asignado a la sección.';
    END IF;

    SELECT dia_semana
    INTO v_dia_semana
    FROM seccion_horario
    WHERE id_horario = p_id_horario
      AND id_seccion = p_id_seccion;

    IF v_dia_semana IS NULL THEN
        RAISE EXCEPTION
            'El horario no pertenece a la sección.';
    END IF;

    IF EXTRACT(ISODOW FROM p_fecha) <> v_dia_semana THEN
        RAISE EXCEPTION
            'La fecha seleccionada no corresponde al día del horario.';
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

    /*
     * Todos comienzan presentes.
     */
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
      AND m.estado = 'CONFIRMADA';

    RETURN v_id_sesion;
END;
$$;


-- =========================================================
-- 15. MARCAR PRESENTE O AUSENTE
-- =========================================================

CREATE OR REPLACE FUNCTION fn_marcar_asistencia(
    p_id_sesion BIGINT,
    p_id_detalle BIGINT,
    p_asistio BOOLEAN,
    p_id_usuario BIGINT
)
RETURNS VOID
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


-- =========================================================
-- 16. CERRAR ASISTENCIA
-- =========================================================

CREATE OR REPLACE FUNCTION fn_cerrar_asistencia(
    p_id_sesion BIGINT,
    p_id_usuario BIGINT
)
RETURNS TABLE (
    presentes INTEGER,
    ausentes INTEGER
)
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


-- =========================================================
-- 17. TARIFAS
-- =========================================================

CREATE TABLE tarifa_periodo (
    id_tarifa BIGINT GENERATED ALWAYS AS IDENTITY,
    id_periodo BIGINT NOT NULL,
    costo_matricula NUMERIC(10,2) NOT NULL,
    costo_credito_mensual NUMERIC(10,2) NOT NULL,
    cantidad_mensualidades SMALLINT NOT NULL,

    CONSTRAINT pk_tarifa_periodo
        PRIMARY KEY (id_tarifa),

    CONSTRAINT fk_tarifa_periodo
        FOREIGN KEY (id_periodo)
        REFERENCES periodo_academico(id_periodo)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT uq_tarifa_periodo
        UNIQUE (id_periodo),

    CONSTRAINT ck_tarifa_matricula
        CHECK (costo_matricula >= 0),

    CONSTRAINT ck_tarifa_credito
        CHECK (costo_credito_mensual > 0),

    CONSTRAINT ck_tarifa_cuotas
        CHECK (cantidad_mensualidades BETWEEN 1 AND 12)
);

CREATE TABLE pago (
    id_pago BIGINT GENERATED ALWAYS AS IDENTITY,
    id_matricula BIGINT NOT NULL,
    tipo_pago VARCHAR(20) NOT NULL,
    numero_mensualidad SMALLINT,
    monto NUMERIC(10,2) NOT NULL,
    fecha_pago DATE NOT NULL DEFAULT CURRENT_DATE,
    medio_pago VARCHAR(20) NOT NULL,
    referencia VARCHAR(100),
    estado VARCHAR(20) NOT NULL DEFAULT 'CONFIRMADO',
    registrado_por BIGINT NOT NULL,

    CONSTRAINT pk_pago
        PRIMARY KEY (id_pago),

    CONSTRAINT fk_pago_matricula
        FOREIGN KEY (id_matricula)
        REFERENCES matricula(id_matricula)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT fk_pago_usuario
        FOREIGN KEY (registrado_por)
        REFERENCES usuario(id_usuario)
        ON UPDATE RESTRICT
        ON DELETE RESTRICT,

    CONSTRAINT ck_pago_tipo
        CHECK (
            tipo_pago IN (
                'MATRICULA',
                'MENSUALIDAD'
            )
        ),

    CONSTRAINT ck_pago_monto
        CHECK (monto > 0),

    CONSTRAINT ck_pago_medio
        CHECK (
            medio_pago IN (
                'EFECTIVO',
                'TARJETA',
                'TRANSFERENCIA',
                'DEPOSITO'
            )
        ),

    CONSTRAINT ck_pago_estado
        CHECK (
            estado IN (
                'CONFIRMADO',
                'ANULADO'
            )
        ),

    CONSTRAINT ck_pago_numero
        CHECK (
            (
                tipo_pago = 'MATRICULA'
                AND numero_mensualidad IS NULL
            )
            OR
            (
                tipo_pago = 'MENSUALIDAD'
                AND numero_mensualidad > 0
            )
        )
);


-- =========================================================
-- 18. VISTA DE RESULTADOS ACADÉMICOS
-- =========================================================

CREATE VIEW v_resultado_curso AS
SELECT
    dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion,

    COUNT(e.id_evaluacion) AS evaluaciones,

    COUNT(c.id_calificacion) AS calificaciones_registradas,

    SUM(
        ROUND(c.nota, 0)
        * e.peso_porcentaje
        / 100
    ) AS promedio_ponderado,

    CASE
        WHEN COUNT(e.id_evaluacion)
             = COUNT(c.id_calificacion)
         AND SUM(e.peso_porcentaje) = 100
        THEN ROUND(
            SUM(
                ROUND(c.nota, 0)
                * e.peso_porcentaje
                / 100
            ),
            0
        )::SMALLINT
        ELSE NULL
    END AS nota_final,

    CASE
        WHEN COUNT(e.id_evaluacion)
             <> COUNT(c.id_calificacion)
        THEN 'PENDIENTE'

        WHEN SUM(e.peso_porcentaje) <> 100
        THEN 'PENDIENTE'

        WHEN ROUND(
            SUM(
                ROUND(c.nota, 0)
                * e.peso_porcentaje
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

LEFT JOIN calificacion c
    ON c.id_detalle = dm.id_detalle
   AND c.id_evaluacion = e.id_evaluacion

GROUP BY
    dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion;


-- =========================================================
-- 19. VISTA DEL COSTO DE MATRÍCULA
-- =========================================================

CREATE VIEW v_costo_matricula AS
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
   AND dm.estado = 'INSCRITO'

INNER JOIN seccion s
    ON s.id_seccion = dm.id_seccion

INNER JOIN plan_curso pc
    ON pc.id_plan_curso = s.id_plan_curso

GROUP BY
    m.id_matricula,
    tp.id_tarifa;


-- =========================================================
-- 20. VISTA DE ASISTENCIA
-- =========================================================

CREATE VIEW v_resumen_asistencia AS
SELECT
    dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion,

    COUNT(a.id_asistencia) AS total_clases,

    COUNT(*) FILTER (
        WHERE a.asistio = TRUE
    ) AS asistencias,

    COUNT(*) FILTER (
        WHERE a.asistio = FALSE
    ) AS faltas,

    ROUND(
        COUNT(*) FILTER (
            WHERE a.asistio = TRUE
        )::NUMERIC
        /
        NULLIF(COUNT(a.id_asistencia), 0)
        * 100,
        2
    ) AS porcentaje_asistencia

FROM detalle_matricula dm

LEFT JOIN asistencia a
    ON a.id_detalle = dm.id_detalle

LEFT JOIN sesion_clase sc
    ON sc.id_sesion = a.id_sesion
   AND sc.estado = 'CERRADA'

GROUP BY
    dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion;


-- =========================================================
-- 21. ÍNDICES
-- =========================================================

CREATE INDEX ix_plan_curso_plan
ON plan_curso(id_plan);

CREATE INDEX ix_plan_curso_curso
ON plan_curso(id_curso);

CREATE INDEX ix_estudiante_apellidos
ON estudiante(apellidos);

CREATE INDEX ix_estudiante_plan_estudiante
ON estudiante_plan(id_estudiante);

CREATE INDEX ix_seccion_periodo
ON seccion(id_periodo);

CREATE INDEX ix_seccion_docente
ON seccion(id_docente);

CREATE INDEX ix_horario_seccion
ON seccion_horario(id_seccion);

CREATE INDEX ix_matricula_estudiante
ON matricula(id_estudiante_plan);

CREATE INDEX ix_matricula_periodo
ON matricula(id_periodo);

CREATE INDEX ix_detalle_seccion
ON detalle_matricula(id_seccion);

CREATE INDEX ix_evaluacion_seccion
ON evaluacion(id_seccion);

CREATE INDEX ix_calificacion_detalle
ON calificacion(id_detalle);

CREATE INDEX ix_sesion_seccion
ON sesion_clase(id_seccion);

CREATE INDEX ix_asistencia_detalle
ON asistencia(id_detalle);

CREATE INDEX ix_pago_matricula
ON pago(id_matricula);


-- =========================================================
-- 22. DATOS INICIALES
-- =========================================================

INSERT INTO rol (codigo, nombre)
VALUES
    ('ADMINISTRADOR', 'Administrador'),
    ('DOCENTE', 'Docente'),
    ('ACADEMICO', 'Personal académico');
	
INSERT INTO carrera (
    codigo,
    nombre
)
VALUES (
    'ISI',
    'Ingeniería de Sistemas e Informática'
);

INSERT INTO plan_estudio (
    id_carrera,
    codigo,
    nombre,
    cantidad_ciclos,
    estado
)
SELECT
    id_carrera,
    'ISI-2026',
    'Plan de estudios de Ingeniería de Sistemas e Informática',
    10,
    'BORRADOR'
FROM carrera
WHERE codigo = 'ISI';


-- =========================================================
-- 23. CURSOS DE LA MALLA
-- =========================================================

CREATE TEMP TABLE carga_curso (
    codigo VARCHAR(30),
    nombre VARCHAR(150),
    ciclo SMALLINT,
    tipo VARCHAR(20)
);

INSERT INTO carga_curso (
    codigo,
    nombre,
    ciclo,
    tipo
)
VALUES
    ('ISI001', 'Introducción a la Vida Universitaria', 1, 'OBLIGATORIO'),
    ('ISI002', 'Individuo y Medio Ambiente', 1, 'OBLIGATORIO'),
    ('ISI003', 'Inglés 1', 1, 'OBLIGATORIO'),
    ('ISI004', 'Comprensión y Redacción de Textos 1', 1, 'OBLIGATORIO'),
    ('ISI005', 'Principios de Algoritmos', 1, 'OBLIGATORIO'),
    ('ISI006', 'Matemática 1', 1, 'OBLIGATORIO'),

    ('ISI007', 'Introducción a las TIC', 2, 'OBLIGATORIO'),
    ('ISI008', 'Inglés 2', 2, 'OBLIGATORIO'),
    ('ISI009', 'Comprensión y Redacción de Textos 2', 2, 'OBLIGATORIO'),
    ('ISI010', 'Matemática 2', 2, 'OBLIGATORIO'),
    ('ISI011', 'Matemática Discreta', 2, 'OBLIGATORIO'),
    ('ISI012', 'Problemas y Desafíos en el Perú Actual', 2, 'OBLIGATORIO'),
    ('ISI013', 'Estadística Descriptiva y Probabilidades', 2, 'OBLIGATORIO'),

    ('ISI014', 'Cálculo 1', 3, 'OBLIGATORIO'),
    ('ISI015', 'Inglés 3', 3, 'OBLIGATORIO'),
    ('ISI016', 'Ciudadanía y Reflexión Ética', 3, 'OBLIGATORIO'),
    ('ISI017', 'Taller de Programación', 3, 'OBLIGATORIO'),
    ('ISI018', 'Estadística Inferencial', 3, 'OBLIGATORIO'),
    ('ISI019', 'Mecánica Clásica', 3, 'OBLIGATORIO'),
    ('ISI020', 'Laboratorio de Mecánica Clásica', 3, 'OBLIGATORIO'),

    ('ISI021', 'Inglés 4', 4, 'OBLIGATORIO'),
    ('ISI022', 'Investigación Académica', 4, 'OBLIGATORIO'),
    ('ISI023', 'Programación Orientada a Objetos', 4, 'OBLIGATORIO'),
    ('ISI024', 'Base de Datos', 4, 'OBLIGATORIO'),
    ('ISI025', 'Análisis y Diseño de Algoritmos', 4, 'OBLIGATORIO'),
    ('ISI026', 'Cálculo 2', 4, 'OBLIGATORIO'),
    ('ISI027', 'Fundamentos de Electromagnetismo', 4, 'OBLIGATORIO'),
    ('ISI028', 'Laboratorio de Fundamentos de Electromagnetismo', 4, 'OBLIGATORIO'),

    ('ISI029', 'Taller de Programación Web', 5, 'OBLIGATORIO'),
    ('ISI030', 'Sistemas Operativos', 5, 'OBLIGATORIO'),
    ('ISI031', 'Algoritmos y Estructuras de Datos', 5, 'OBLIGATORIO'),
    ('ISI032', 'Redes y Comunicación de Datos 1', 5, 'OBLIGATORIO'),
    ('ISI033', 'Herramientas Informáticas para la Toma de Decisiones', 5, 'OBLIGATORIO'),
    ('ISI034', 'Diseño de Patrones', 5, 'OBLIGATORIO'),
    ('ISI035', 'Base de Datos 2', 5, 'OBLIGATORIO'),

    ('ISI036', 'Gestión de Proyectos', 6, 'OBLIGATORIO'),
    ('ISI037', 'Análisis y Diseño de Sistemas de Información', 6, 'OBLIGATORIO'),
    ('ISI038', 'Curso Integrador 1: Sistemas - Software', 6, 'OBLIGATORIO'),
    ('ISI039', 'Java Script Avanzado', 6, 'OBLIGATORIO'),
    ('ISI040', 'Marcos de Desarrollo Web', 6, 'OBLIGATORIO'),
    ('ISI041', 'Hoja de Estilo en Cascada Avanzado', 6, 'OBLIGATORIO'),
    ('ISI042', 'Administración y Organización de Empresas', 6, 'OBLIGATORIO'),

    ('ISI043', 'Seguridad Informática', 7, 'OBLIGATORIO'),
    ('ISI044', 'Lenguajes de Programación', 7, 'OBLIGATORIO'),
    ('ISI045', 'Teoría de Sistemas', 7, 'OBLIGATORIO'),
    ('ISI046', 'Diseño de Productos y Servicios', 7, 'OBLIGATORIO'),
    ('ISI047', 'Desarrollo Web Integrado', 7, 'OBLIGATORIO'),
    ('ISI048', 'Herramientas de Desarrollo', 7, 'OBLIGATORIO'),
    ('ISI049', 'Liderazgo y Gestión de Equipos', 7, 'OBLIGATORIO'),

    ('ISI050', 'Innovación y Transformación Digital', 8, 'OBLIGATORIO'),
    ('ISI051', 'Diseño e Implementación de Arquitectura Empresarial', 8, 'OBLIGATORIO'),
    ('ISI052', 'Herramientas de Prototipado', 8, 'OBLIGATORIO'),
    ('ISI053', 'Gestión del Servicio TI', 8, 'OBLIGATORIO'),
    ('ISI054', 'Inteligencia de Negocios', 8, 'OBLIGATORIO'),
    ('ISI055', 'Herramientas para la Comunicación Efectiva', 8, 'OBLIGATORIO'),
    ('ISI056', 'Negociación y Narrativa', 8, 'OBLIGATORIO'),

    ('ISI057', 'Curso Integrador 2: Sistemas', 9, 'OBLIGATORIO'),
    ('ISI058', 'Interacción Hombre Máquina', 9, 'OBLIGATORIO'),
    ('ISI059', 'Planeamiento Estratégico de las TICs', 9, 'OBLIGATORIO'),
    ('ISI060', 'Formación para la Investigación - Sistemas', 9, 'OBLIGATORIO'),
    ('ISI061', 'Sistemas de Información Empresarial', 9, 'OBLIGATORIO'),
    ('ISI062', 'Gestión del Conocimiento', 9, 'OBLIGATORIO'),

    ('ISI063', 'Taller de Investigación - Sistemas', 10, 'OBLIGATORIO'),
    ('ISI064', 'Herramientas de Desarrollo Profesional - TIC', 10, 'OBLIGATORIO'),
    ('ISI065', 'Ética Profesional', 10, 'OBLIGATORIO'),
    ('ISI066', 'Formación para la Empleabilidad', 10, 'OBLIGATORIO'),
    ('ISI067', 'Servicios Cloud', 10, 'OBLIGATORIO'),
    ('ISI068', 'Ingeniería Económica', 10, 'OBLIGATORIO'),
    ('ISI069', 'Electivo 1', 10, 'ELECTIVO');

INSERT INTO curso (
    codigo,
    nombre,
    tipo
)
SELECT
    codigo,
    nombre,
    tipo
FROM carga_curso;

INSERT INTO plan_curso (
    id_plan,
    id_curso,
    ciclo
)
SELECT
    pe.id_plan,
    c.id_curso,
    cc.ciclo
FROM carga_curso cc

INNER JOIN curso c
    ON c.codigo = cc.codigo

CROSS JOIN plan_estudio pe

WHERE pe.codigo = 'ISI-2026';

DROP TABLE carga_curso;

COMMIT;


BEGIN;

-- =========================================================
-- 1. EVITAR INSCRIBIRSE EN DOS SECCIONES DEL MISMO CURSO
-- =========================================================

CREATE OR REPLACE FUNCTION fn_validar_curso_repetido_matricula()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_periodo_matricula BIGINT;
    v_periodo_seccion BIGINT;
    v_curso BIGINT;
BEGIN
    -- Obtener el periodo de la matrícula.
    SELECT m.id_periodo
    INTO v_periodo_matricula
    FROM matricula m
    WHERE m.id_matricula = NEW.id_matricula;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'La matrícula % no existe.',
            NEW.id_matricula;
    END IF;

    -- Obtener el periodo y el curso de la sección.
    SELECT s.id_periodo, pc.id_curso
    INTO v_periodo_seccion, v_curso
    FROM seccion s
    INNER JOIN plan_curso pc
        ON pc.id_plan_curso = s.id_plan_curso
    WHERE s.id_seccion = NEW.id_seccion;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'La sección % no existe o no tiene un curso asociado.',
            NEW.id_seccion;
    END IF;

    -- La matrícula y la sección deben pertenecer
    -- al mismo periodo académico.
    IF v_periodo_matricula <> v_periodo_seccion THEN
        RAISE EXCEPTION
            'La sección y la matrícula pertenecen a periodos académicos diferentes.';
    END IF;

    -- Solo se valida la duplicidad para inscripciones activas.
    IF NEW.estado = 'INSCRITO' THEN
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
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_curso_repetido_matricula
ON detalle_matricula;

CREATE TRIGGER trg_validar_curso_repetido_matricula
BEFORE INSERT OR UPDATE OF id_matricula, id_seccion, estado
ON detalle_matricula
FOR EACH ROW
EXECUTE FUNCTION fn_validar_curso_repetido_matricula();


-- =========================================================
-- 2. CORREGIR LA VISTA DE RESULTADOS ACADÉMICOS
-- =========================================================

CREATE OR REPLACE VIEW v_resultado_curso AS
SELECT
    dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion,

    COUNT(e.id_evaluacion) AS evaluaciones,

    COUNT(c.id_calificacion) AS calificaciones_registradas,

    SUM(
        ROUND(c.nota, 0)
        * e.peso_porcentaje
        / 100
    ) AS promedio_ponderado,

    CASE
        WHEN COUNT(e.id_evaluacion) = 0
            THEN NULL

        WHEN COUNT(e.id_evaluacion)
             <> COUNT(c.id_calificacion)
            THEN NULL

        WHEN SUM(e.peso_porcentaje) <> 100
            THEN NULL

        ELSE ROUND(
            SUM(
                ROUND(c.nota, 0)
                * e.peso_porcentaje
                / 100
            ),
            0
        )::SMALLINT
    END AS nota_final,

    CASE
        WHEN COUNT(e.id_evaluacion) = 0
            THEN 'PENDIENTE'

        WHEN COUNT(e.id_evaluacion)
             <> COUNT(c.id_calificacion)
            THEN 'PENDIENTE'

        WHEN SUM(e.peso_porcentaje) <> 100
            THEN 'PENDIENTE'

        WHEN ROUND(
            SUM(
                ROUND(c.nota, 0)
                * e.peso_porcentaje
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

LEFT JOIN calificacion c
    ON c.id_detalle = dm.id_detalle
   AND c.id_evaluacion = e.id_evaluacion

GROUP BY
    dm.id_detalle,
    dm.id_matricula,
    dm.id_seccion;


-- =========================================================
-- 3. REFORZAR LA APERTURA DE ASISTENCIA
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

    -- Obtener los datos del periodo académico.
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

    -- Solo se permite registrar asistencia cuando
    -- el periodo está en curso.
    IF v_estado_periodo <> 'EN_CURSO' THEN
        RAISE EXCEPTION
            'El periodo académico no está en curso.';
    END IF;

    -- La fecha de la sesión debe estar dentro del periodo.
    IF p_fecha IS NULL
       OR p_fecha < v_fecha_inicio
       OR p_fecha > v_fecha_fin THEN
        RAISE EXCEPTION
            'La fecha de la sesión está fuera del periodo académico.';
    END IF;

    -- Verificar que el horario pertenezca a la sección.
    SELECT sh.dia_semana
    INTO v_dia_semana
    FROM seccion_horario sh
    WHERE sh.id_horario = p_id_horario
      AND sh.id_seccion = p_id_seccion;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'El horario no pertenece a la sección.';
    END IF;

    -- La fecha debe coincidir con el día programado.
    IF EXTRACT(ISODOW FROM p_fecha) <> v_dia_semana THEN
        RAISE EXCEPTION
            'La fecha seleccionada no corresponde al día del horario.';
    END IF;

    -- Evitar duplicar una sesión del mismo horario y fecha.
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

    -- Crear la sesión.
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

    -- Registrar como presentes a los estudiantes
    -- con matrícula confirmada e inscripción vigente.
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
      AND m.estado = 'CONFIRMADA'
      AND m.id_periodo = (
          SELECT s.id_periodo
          FROM seccion s
          WHERE s.id_seccion = p_id_seccion
      );

    RETURN v_id_sesion;
END;
$$;

COMMIT;
