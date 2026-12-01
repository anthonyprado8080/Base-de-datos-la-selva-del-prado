-- =====================================================================
-- 08. APLICACIÓN WEB (Laravel)  (conectado a bd_selva_prado, después de 06)
-- Contraseñas con las que cada empleado entra al sistema web.
-- Las contraseñas NO se guardan: solo su hash bcrypt, que genera Laravel.
-- =====================================================================
BEGIN;

CREATE TABLE IF NOT EXISTS acceso_web (
    id_empleado     INT           NOT NULL,
    clave_hash      VARCHAR(255)  NOT NULL,
    recordar_token  VARCHAR(100),
    ultimo_acceso   TIMESTAMPTZ,
    CONSTRAINT pk_acceso_web PRIMARY KEY (id_empleado),
    CONSTRAINT fk_acceso_empleado FOREIGN KEY (id_empleado) REFERENCES empleado,
    CONSTRAINT ck_acceso_hash CHECK (clave_hash ~ '^\$2[aby]\$')
);
COMMENT ON TABLE acceso_web IS 'Acceso al sistema web: hash bcrypt de la contraseña de cada empleado.';

-- Solo la aplicación lee y escribe esta tabla (el rol de administrador no ve los hashes).
GRANT SELECT, INSERT, UPDATE ON acceso_web TO rol_selva_app;

COMMIT;
