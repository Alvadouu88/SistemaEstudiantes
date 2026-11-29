-- =========================================================
-- MIGRACIÓN 05: USUARIOS
--
-- * Se quita el rol ACADEMICO: ninguna ruta de la aplicación lo usa
--   (un usuario que solo lo tuviera entraba sin poder hacer nada).
--   Roles: ADMINISTRADOR y DOCENTE.
-- * El nombre de usuario se guarda en minúsculas: así la unicidad no
--   depende de mayúsculas ("CMendoza" y "cmendoza" eran dos usuarios).
--
-- Orden: basededatosuniversidad.sql -> migracion_01 … migracion_05 -> inserts.sql
-- =========================================================

BEGIN;

-- =========================================================
-- 1. ROL ACADEMICO
-- =========================================================

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM usuario_rol ur
        INNER JOIN rol r ON r.id_rol = ur.id_rol
        WHERE r.codigo = 'ACADEMICO'
    ) THEN
        RAISE EXCEPTION 'Hay usuarios con el rol ACADEMICO: asígneles otro rol antes de migrar.';
    END IF;
END;
$$;

DELETE FROM rol WHERE codigo = 'ACADEMICO';


-- =========================================================
-- 2. NOMBRE DE USUARIO EN MINÚSCULAS
-- =========================================================

UPDATE usuario
SET nombre_usuario = lower(trim(nombre_usuario))
WHERE nombre_usuario <> lower(trim(nombre_usuario));

ALTER TABLE usuario
    ADD CONSTRAINT ck_usuario_nombre_minusculas
        CHECK (nombre_usuario = lower(trim(nombre_usuario)) AND length(nombre_usuario) >= 4);

COMMIT;
