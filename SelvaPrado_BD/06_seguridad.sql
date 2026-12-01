-- =====================================================================
-- 06. SEGURIDAD: roles por puesto de trabajo
-- El personal NO toca las tablas directamente: usa vistas y funciones.
-- =====================================================================
BEGIN;

DO $$
DECLARE r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['rol_selva_admin','rol_selva_cajero','rol_selva_mozo','rol_selva_cocina',
                             'rol_selva_app'] LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN', r);
        END IF;
    END LOOP;
END $$;

REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO rol_selva_admin, rol_selva_cajero, rol_selva_mozo, rol_selva_cocina;

-- COCINA / BAR
GRANT SELECT ON vw_comanda TO rol_selva_cocina;
GRANT EXECUTE ON FUNCTION fn_estado_linea(INT,TEXT) TO rol_selva_cocina;

-- MOZO
GRANT SELECT ON vw_carta_disponible, vw_estado_mesas, vw_comanda, vw_total_pedido,
                vw_detalle_pedido TO rol_selva_mozo;
GRANT EXECUTE ON FUNCTION
    fn_abrir_pedido(INT,TEXT,TIMESTAMPTZ),
    fn_agregar_producto(INT,TEXT,INT,TEXT,TIMESTAMPTZ),
    fn_cerrar_pedido(INT,TIMESTAMPTZ),
    fn_estado_linea(INT,TEXT)
TO rol_selva_mozo;

-- CAJERO = todo lo del mozo + caja y cobros
GRANT rol_selva_mozo TO rol_selva_cajero;
GRANT SELECT ON vw_comprobante_detallado, vw_caja_diaria, vw_arqueo_caja TO rol_selva_cajero;
GRANT EXECUTE ON FUNCTION
    fn_registrar_cliente(TEXT,TEXT,TEXT,TEXT),
    fn_abrir_caja(TEXT,NUMERIC,TIMESTAMPTZ),
    fn_movimiento_caja(TEXT,TEXT,NUMERIC,TIMESTAMPTZ),
    fn_cerrar_caja(NUMERIC,TEXT,TIMESTAMPTZ),
    fn_cobrar(INT,TEXT,JSONB,INT,TIMESTAMPTZ),
    fn_anular_pedido(INT,TEXT,TEXT,TIMESTAMPTZ)
TO rol_selva_cajero;

-- ADMINISTRADOR = todo lo del cajero + gestión de catálogos (sin borrar)
GRANT rol_selva_cajero TO rol_selva_admin;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_selva_admin;
GRANT INSERT, UPDATE ON negocio, tasa_igv, empleado, mesa, categoria, producto,
                        cliente, metodo_pago, serie_comprobante TO rol_selva_admin;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rol_selva_admin;

-- APLICACIÓN WEB (Laravel) = permisos del administrador. La aplicación autentica a cada
-- empleado y le muestra solo lo de su puesto; la base registra el DNI que la aplicación
-- indica (fn_empleado_sesion), pero nunca acepta otra fecha (fn_fecha_operacion).
GRANT rol_selva_admin TO rol_selva_app;

COMMIT;

-- Usuario con el que se conecta la aplicación (hacerlo con una contraseña segura):
--   CREATE ROLE selva_web LOGIN PASSWORD '...' IN ROLE rol_selva_app;

-- Para crear una persona que inicie sesión (hacerlo en pgAdmin, con TU contraseña):
--   Login/Group Roles > Create > Login/Group Role
--   pestaña Definition: contraseña | Privileges: Can login = Sí
--   pestaña Membership: agregar rol_selva_mozo (o el que corresponda)
