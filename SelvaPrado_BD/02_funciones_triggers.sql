-- =====================================================================
-- 02. TRIGGERS (hacen cumplir las reglas) Y FUNCIONES (operaciones)
-- =====================================================================
BEGIN;

-- ---------------------------------------------------------------------
-- A. IGV vigente en una fecha
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_tasa_igv(p_fecha DATE DEFAULT CURRENT_DATE)
RETURNS NUMERIC LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public, pg_temp AS $$
DECLARE v_tasa NUMERIC;
BEGIN
    SELECT t.tasa INTO v_tasa
      FROM tasa_igv t JOIN negocio n ON n.regimen_igv = t.regimen
     WHERE t.vigente_desde <= p_fecha
     ORDER BY t.vigente_desde DESC LIMIT 1;
    IF v_tasa IS NULL THEN
        RAISE EXCEPTION 'No hay tasa de IGV configurada para la fecha %', p_fecha;
    END IF;
    RETURN v_tasa;
END $$;

-- Total de un pedido (no cuenta líneas anuladas)
CREATE OR REPLACE FUNCTION fn_total_pedido(p_id_pedido INT)
RETURNS NUMERIC LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp AS $$
    SELECT coalesce(sum(subtotal), 0)::NUMERIC(10,2)
      FROM detalle_pedido
     WHERE id_pedido = p_id_pedido AND estado_linea <> 'ANULADO';
$$;

-- Verifica que un empleado esté activo y tenga uno de los roles pedidos
CREATE OR REPLACE FUNCTION fn_validar_empleado(p_id INT, VARIADIC p_roles TEXT[])
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM empleado
                    WHERE id_empleado = p_id AND activo AND rol = ANY (p_roles)) THEN
        RAISE EXCEPTION 'El empleado % no existe, está inactivo o no tiene el rol requerido (%)',
                        p_id, array_to_string(p_roles, ', ');
    END IF;
END $$;

-- ¿El usuario conectado es superusuario? (solo para carga de datos y mantenimiento)
CREATE OR REPLACE FUNCTION fn_es_superusuario()
RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp AS $$
    SELECT coalesce((SELECT rolsuper FROM pg_roles WHERE rolname = session_user), FALSE);
$$;

-- ¿El usuario conectado es la aplicación web de confianza (miembro de rol_selva_app)?
-- La aplicación autentica a cada empleado con su propia contraseña y luego indica su DNI.
CREATE OR REPLACE FUNCTION fn_es_aplicacion()
RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp AS $$
    SELECT EXISTS (SELECT 1 FROM pg_roles r
                    WHERE r.rolname = 'rol_selva_app'
                      AND pg_has_role(session_user, r.oid, 'MEMBER'));
$$;

-- Empleado que realiza la operación.
-- Si el usuario conectado está vinculado a un empleado (empleado.usuario_bd), se usa
-- ese empleado y no se acepta el DNI de otra persona. Sin vínculo, solo un superusuario
-- o la aplicación web (rol_selva_app) pueden operar indicando el DNI.
CREATE OR REPLACE FUNCTION fn_empleado_sesion(p_dni TEXT)
RETURNS INT LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public, pg_temp AS $$
DECLARE v_id INT; v_dni TEXT;
BEGIN
    SELECT id_empleado, dni INTO v_id, v_dni FROM empleado WHERE usuario_bd = session_user;
    IF v_id IS NOT NULL THEN
        IF p_dni IS NOT NULL AND p_dni <> v_dni THEN
            RAISE EXCEPTION 'El usuario % solo puede operar con su propio DNI', session_user;
        END IF;
        RETURN v_id;
    END IF;
    IF NOT (fn_es_superusuario() OR fn_es_aplicacion()) THEN
        RAISE EXCEPTION 'El usuario % no está vinculado a ningún empleado (empleado.usuario_bd)',
                        session_user;
    END IF;
    SELECT id_empleado INTO v_id FROM empleado WHERE dni = p_dni;
    IF v_id IS NULL THEN RAISE EXCEPTION 'No existe un empleado con DNI %', p_dni; END IF;
    RETURN v_id;
END $$;

-- Fecha de la operación: el personal siempre opera con la hora actual.
-- Solo un superusuario puede indicar otra fecha (para cargar datos de prueba).
CREATE OR REPLACE FUNCTION fn_fecha_operacion(p_fecha TIMESTAMPTZ)
RETURNS TIMESTAMPTZ LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public, pg_temp AS $$
BEGIN
    IF p_fecha IS DISTINCT FROM now() AND NOT fn_es_superusuario() THEN
        RAISE EXCEPTION 'Las operaciones se registran con la fecha y hora actual';
    END IF;
    RETURN coalesce(p_fecha, now());
END $$;

-- ---------------------------------------------------------------------
-- B. TRIGGER: historial de precios
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION tg_historial_precio() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    INSERT INTO historial_precio (id_producto, precio_anterior, precio_nuevo)
    VALUES (OLD.id_producto, OLD.precio, NEW.precio);
    RETURN NEW;
END $$;

CREATE TRIGGER trg_producto_precio
AFTER UPDATE OF precio ON producto
FOR EACH ROW WHEN (OLD.precio IS DISTINCT FROM NEW.precio)
EXECUTE FUNCTION tg_historial_precio();

-- ---------------------------------------------------------------------
-- C. TRIGGER: pedido (mesa, mozo y avance de estados)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION tg_pedido() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_total NUMERIC; v_pagado NUMERIC;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'Los pedidos no se eliminan: se anulan';
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF NEW.estado_pedido <> 'ABIERTO' THEN
            RAISE EXCEPTION 'Un pedido nuevo debe empezar ABIERTO';
        END IF;
        PERFORM fn_validar_empleado(NEW.id_mozo, 'MOZO', 'ADMIN');
        IF NEW.id_mesa IS NOT NULL AND NOT EXISTS
           (SELECT 1 FROM mesa WHERE id_mesa = NEW.id_mesa AND operativa) THEN
            RAISE EXCEPTION 'La mesa está en mantenimiento o no existe';
        END IF;
        IF EXISTS (SELECT 1 FROM pedido WHERE id_mesa = NEW.id_mesa
                      AND estado_pedido IN ('ABIERTO','CERRADO')) THEN
            RAISE EXCEPTION 'La mesa ya tiene un pedido abierto o pendiente de cobro';
        END IF;
        RETURN NEW;
    END IF;

    -- UPDATE
    IF OLD.estado_pedido = 'ANULADO' THEN
        RAISE EXCEPTION 'Un pedido ANULADO ya no se modifica';
    END IF;
    IF (NEW.tipo_pedido, NEW.id_mozo, NEW.fecha_hora_apertura)
       IS DISTINCT FROM (OLD.tipo_pedido, OLD.id_mozo, OLD.fecha_hora_apertura) THEN
        RAISE EXCEPTION 'No se puede cambiar el tipo, el mozo ni la apertura de un pedido';
    END IF;
    IF NEW.id_mesa IS DISTINCT FROM OLD.id_mesa THEN      -- cambio de mesa
        IF OLD.estado_pedido <> 'ABIERTO' THEN
            RAISE EXCEPTION 'Solo un pedido ABIERTO puede cambiar de mesa';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM mesa WHERE id_mesa = NEW.id_mesa AND operativa) THEN
            RAISE EXCEPTION 'La mesa de destino está en mantenimiento o no existe';
        END IF;
        IF EXISTS (SELECT 1 FROM pedido WHERE id_mesa = NEW.id_mesa
                      AND estado_pedido IN ('ABIERTO','CERRADO')) THEN
            RAISE EXCEPTION 'La mesa de destino está ocupada';
        END IF;
    END IF;

    IF NEW.estado_pedido = OLD.estado_pedido THEN
        IF OLD.estado_pedido = 'PAGADO' THEN
            RAISE EXCEPTION 'Un pedido PAGADO ya no se modifica';
        END IF;
        RETURN NEW;
    END IF;

    IF NOT ( (OLD.estado_pedido = 'ABIERTO' AND NEW.estado_pedido IN ('CERRADO','ANULADO'))
          OR (OLD.estado_pedido = 'CERRADO' AND NEW.estado_pedido IN ('PAGADO','ANULADO'))
          -- Solo se vuelve de PAGADO a CERRADO si el comprobante fue anulado
          OR (OLD.estado_pedido = 'PAGADO'  AND NEW.estado_pedido = 'CERRADO'
              AND NOT EXISTS (SELECT 1 FROM comprobante
                               WHERE id_pedido = OLD.id_pedido AND estado = 'EMITIDO')) ) THEN
        RAISE EXCEPTION 'Cambio de estado no permitido: % -> %', OLD.estado_pedido, NEW.estado_pedido;
    END IF;

    IF NEW.estado_pedido = 'CERRADO' AND fn_total_pedido(NEW.id_pedido) = 0 THEN
        RAISE EXCEPTION 'No se puede cerrar un pedido sin productos';
    END IF;

    IF NEW.estado_pedido = 'ANULADO' THEN
        PERFORM fn_validar_empleado(NEW.id_anulado_por, 'CAJERO', 'ADMIN');
    END IF;

    IF NEW.estado_pedido = 'PAGADO' THEN
        SELECT c.total_pagar, coalesce(sum(p.monto), 0) INTO v_total, v_pagado
          FROM comprobante c LEFT JOIN pago p USING (id_comprobante)
         WHERE c.id_pedido = NEW.id_pedido AND c.estado = 'EMITIDO'
         GROUP BY c.id_comprobante;
        IF v_total IS NULL OR v_pagado <> v_total THEN
            RAISE EXCEPTION 'Para marcar PAGADO se necesita un comprobante con sus pagos completos';
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_pedido
BEFORE INSERT OR UPDATE OR DELETE ON pedido
FOR EACH ROW EXECUTE FUNCTION tg_pedido();

-- ---------------------------------------------------------------------
-- D. TRIGGER: detalle del pedido
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION tg_detalle() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_estado TEXT; v_apertura TIMESTAMPTZ; v_prod producto%ROWTYPE; v_orden TEXT[] :=
        ARRAY['PENDIENTE','EN_PREPARACION','LISTO','ENTREGADO'];
BEGIN
    -- Bloquea el pedido para que nadie lo cobre mientras se modifica
    SELECT estado_pedido, fecha_hora_apertura INTO v_estado, v_apertura FROM pedido
     WHERE id_pedido = CASE WHEN TG_OP = 'DELETE' THEN OLD.id_pedido ELSE NEW.id_pedido END
       FOR UPDATE;

    IF TG_OP = 'INSERT' THEN
        IF v_estado <> 'ABIERTO' THEN
            RAISE EXCEPTION 'Solo se agregan productos a un pedido ABIERTO (está %)', v_estado;
        END IF;
        SELECT * INTO v_prod FROM producto WHERE id_producto = NEW.id_producto;
        IF FOUND AND NOT v_prod.disponible THEN
            RAISE EXCEPTION 'El producto "%" no está disponible', v_prod.nombre;
        END IF;
        IF NEW.hora_registro < v_apertura THEN
            RAISE EXCEPTION 'Una línea no puede registrarse antes de la apertura del pedido';
        END IF;
        NEW.precio_unitario := v_prod.precio;     -- siempre el precio de la carta
        NEW.estado_linea    := 'PENDIENTE';
        RETURN NEW;
    END IF;

    IF TG_OP = 'DELETE' THEN
        IF v_estado <> 'ABIERTO' OR OLD.estado_linea <> 'PENDIENTE' THEN
            RAISE EXCEPTION 'Solo se borra una línea PENDIENTE de un pedido ABIERTO';
        END IF;
        RETURN OLD;
    END IF;

    -- UPDATE
    IF v_estado = 'ANULADO' THEN
        RAISE EXCEPTION 'El pedido está ANULADO';
    END IF;
    IF (NEW.id_pedido, NEW.id_producto, NEW.precio_unitario, NEW.hora_registro)
       IS DISTINCT FROM (OLD.id_pedido, OLD.id_producto, OLD.precio_unitario, OLD.hora_registro) THEN
        RAISE EXCEPTION 'No se puede cambiar el producto, el precio, la hora ni el pedido de una línea';
    END IF;
    IF NEW.observacion IS DISTINCT FROM OLD.observacion AND v_estado <> 'ABIERTO' THEN
        RAISE EXCEPTION 'La observación solo cambia en un pedido ABIERTO';
    END IF;
    IF NEW.cantidad <> OLD.cantidad AND (v_estado <> 'ABIERTO' OR OLD.estado_linea <> 'PENDIENTE') THEN
        RAISE EXCEPTION 'La cantidad solo cambia en una línea PENDIENTE de un pedido ABIERTO';
    END IF;
    IF NEW.estado_linea <> OLD.estado_linea THEN
        IF OLD.estado_linea = 'ANULADO' THEN
            RAISE EXCEPTION 'Una línea anulada no se reactiva';
        ELSIF NEW.estado_linea = 'ANULADO' THEN
            IF v_estado <> 'ABIERTO' OR OLD.estado_linea = 'ENTREGADO' THEN
                RAISE EXCEPTION 'Solo se anulan líneas no entregadas de un pedido ABIERTO';
            END IF;
        ELSIF array_position(v_orden, NEW.estado_linea::TEXT)
              < array_position(v_orden, OLD.estado_linea::TEXT) THEN
            RAISE EXCEPTION 'El estado de cocina no puede retroceder';
        END IF;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_detalle
BEFORE INSERT OR UPDATE OR DELETE ON detalle_pedido
FOR EACH ROW EXECUTE FUNCTION tg_detalle();

-- ---------------------------------------------------------------------
-- E. TRIGGERS: caja
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION tg_turno() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'Los turnos de caja no se eliminan';
    END IF;
    IF TG_OP = 'INSERT' THEN
        PERFORM fn_validar_empleado(NEW.id_cajero, 'CAJERO', 'ADMIN');
    ELSIF OLD.fecha_cierre IS NOT NULL THEN
        RAISE EXCEPTION 'Un turno cerrado ya no se modifica';
    ELSIF (NEW.id_cajero, NEW.fecha_apertura, NEW.monto_inicial)
          IS DISTINCT FROM (OLD.id_cajero, OLD.fecha_apertura, OLD.monto_inicial) THEN
        RAISE EXCEPTION 'Al cerrar no se cambian los datos de apertura';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_turno
BEFORE INSERT OR UPDATE OR DELETE ON turno_caja
FOR EACH ROW EXECUTE FUNCTION tg_turno();

CREATE OR REPLACE FUNCTION tg_movimiento() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION 'Los movimientos de caja no se editan ni eliminan: registre uno inverso';
    END IF;
    PERFORM 1 FROM turno_caja
      WHERE id_turno = NEW.id_turno AND fecha_cierre IS NULL FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El turno de caja está cerrado o no existe';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_movimiento
BEFORE INSERT OR UPDATE OR DELETE ON movimiento_caja
FOR EACH ROW EXECUTE FUNCTION tg_movimiento();

-- ---------------------------------------------------------------------
-- F. TRIGGERS: comprobante y pago
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION tg_comprobante() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_estado TEXT; v_tipo TEXT; v_doc TEXT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'Un comprobante no se elimina: se anula';
    END IF;

    IF TG_OP = 'UPDATE' THEN
        -- Lo único permitido es anular
        IF NOT (OLD.estado = 'EMITIDO' AND NEW.estado = 'ANULADO')
           OR (NEW.id_pedido, NEW.serie, NEW.numero, NEW.id_cliente, NEW.id_turno,
               NEW.fecha_emision, NEW.tasa_igv, NEW.total_pagar)
              IS DISTINCT FROM
              (OLD.id_pedido, OLD.serie, OLD.numero, OLD.id_cliente, OLD.id_turno,
               OLD.fecha_emision, OLD.tasa_igv, OLD.total_pagar) THEN
            RAISE EXCEPTION 'Un comprobante emitido solo puede anularse';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM turno_caja
                        WHERE id_turno = OLD.id_turno AND fecha_cierre IS NULL) THEN
            RAISE EXCEPTION 'No se anula un comprobante de una caja ya cerrada';
        END IF;
        PERFORM fn_validar_empleado(NEW.id_anulado_por, 'ADMIN');
        RETURN NEW;
    END IF;

    -- INSERT
    SELECT estado_pedido INTO v_estado FROM pedido WHERE id_pedido = NEW.id_pedido FOR UPDATE;
    IF v_estado <> 'CERRADO' THEN
        RAISE EXCEPTION 'Solo se cobra un pedido CERRADO (está %)', v_estado;
    END IF;
    PERFORM 1 FROM turno_caja
      WHERE id_turno = NEW.id_turno AND fecha_cierre IS NULL FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No hay una caja abierta para este cobro';
    END IF;

    NEW.total_pagar := fn_total_pedido(NEW.id_pedido);   -- nadie lo digita
    NEW.tasa_igv    := fn_tasa_igv((NEW.fecha_emision AT TIME ZONE 'America/Lima')::DATE);
    NEW.estado      := 'EMITIDO';

    SELECT tipo_comprobante INTO v_tipo FROM serie_comprobante WHERE serie = NEW.serie AND activa;
    IF v_tipo IS NULL THEN
        RAISE EXCEPTION 'La serie % no existe o está inactiva', NEW.serie;
    END IF;
    SELECT tipo_documento INTO v_doc FROM cliente WHERE id_cliente = NEW.id_cliente;
    IF v_tipo = 'FACTURA' AND v_doc IS DISTINCT FROM 'RUC' THEN
        RAISE EXCEPTION 'Una FACTURA requiere un cliente con RUC';
    END IF;
    IF v_tipo = 'BOLETA' AND NEW.total_pagar > 700 AND NEW.id_cliente IS NULL THEN
        RAISE EXCEPTION 'Una BOLETA mayor a S/ 700 requiere identificar al cliente';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_comprobante
BEFORE INSERT OR UPDATE OR DELETE ON comprobante
FOR EACH ROW EXECUTE FUNCTION tg_comprobante();

-- Al terminar la transacción, todo comprobante nuevo debe haber quedado pagado
CREATE OR REPLACE FUNCTION tg_comprobante_completo() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM comprobante c JOIN pedido p USING (id_pedido)
                WHERE c.id_comprobante = NEW.id_comprobante
                  AND c.estado = 'EMITIDO' AND p.estado_pedido <> 'PAGADO') THEN
        RAISE EXCEPTION 'Comprobante incompleto: use la función fn_cobrar';
    END IF;
    RETURN NULL;
END $$;

CREATE CONSTRAINT TRIGGER trg_comprobante_completo
AFTER INSERT ON comprobante
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW EXECUTE FUNCTION tg_comprobante_completo();

CREATE OR REPLACE FUNCTION tg_pago() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_comp comprobante%ROWTYPE; v_pagado NUMERIC; v_efectivo BOOLEAN;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION 'Los pagos no se editan ni eliminan';
    END IF;
    SELECT * INTO v_comp FROM comprobante WHERE id_comprobante = NEW.id_comprobante FOR UPDATE;
    IF v_comp.estado <> 'EMITIDO' THEN
        RAISE EXCEPTION 'El comprobante está anulado';
    END IF;
    SELECT es_efectivo INTO v_efectivo FROM metodo_pago
     WHERE id_metodo = NEW.id_metodo AND activo;
    IF v_efectivo IS NULL THEN
        RAISE EXCEPTION 'Método de pago inexistente o inactivo';
    END IF;
    IF NOT v_efectivo AND NEW.monto_recibido <> NEW.monto THEN
        RAISE EXCEPTION 'Con Yape o tarjeta se recibe el monto exacto (no hay vuelto)';
    END IF;
    SELECT coalesce(sum(monto), 0) INTO v_pagado FROM pago WHERE id_comprobante = NEW.id_comprobante;
    IF v_pagado + NEW.monto > v_comp.total_pagar THEN
        RAISE EXCEPTION 'Los pagos superan el total del comprobante (S/ %)', v_comp.total_pagar;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_pago
BEFORE INSERT OR UPDATE OR DELETE ON pago
FOR EACH ROW EXECUTE FUNCTION tg_pago();

-- =====================================================================
-- G. FUNCIONES DE OPERACIÓN (lo que usa el personal)
-- =====================================================================

-- Abre un pedido. p_numero_mesa = NULL significa "para llevar".
CREATE OR REPLACE FUNCTION fn_abrir_pedido(
    p_numero_mesa INT, p_dni_mozo TEXT, p_fecha TIMESTAMPTZ DEFAULT now())
RETURNS INT LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_mesa INT; v_mozo INT; v_id INT;
BEGIN
    v_mozo  := fn_empleado_sesion(p_dni_mozo);
    p_fecha := fn_fecha_operacion(p_fecha);
    IF p_numero_mesa IS NOT NULL THEN
        SELECT id_mesa INTO v_mesa FROM mesa WHERE numero_mesa = p_numero_mesa;
        IF v_mesa IS NULL THEN RAISE EXCEPTION 'No existe la mesa %', p_numero_mesa; END IF;
    END IF;
    INSERT INTO pedido (tipo_pedido, id_mesa, id_mozo, fecha_hora_apertura)
    VALUES (CASE WHEN v_mesa IS NULL THEN 'LLEVAR' ELSE 'SALON' END, v_mesa, v_mozo, p_fecha)
    RETURNING id_pedido INTO v_id;
    RETURN v_id;
END $$;

CREATE OR REPLACE FUNCTION fn_agregar_producto(
    p_id_pedido INT, p_producto TEXT, p_cantidad INT,
    p_observacion TEXT DEFAULT NULL, p_fecha TIMESTAMPTZ DEFAULT now())
RETURNS INT LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_prod INT; v_id INT;
BEGIN
    p_fecha := fn_fecha_operacion(p_fecha);
    IF NOT EXISTS (SELECT 1 FROM pedido WHERE id_pedido = p_id_pedido) THEN
        RAISE EXCEPTION 'No existe el pedido %', p_id_pedido;
    END IF;
    SELECT id_producto INTO v_prod FROM producto
     WHERE lower(btrim(nombre)) = lower(btrim(p_producto));
    IF v_prod IS NULL THEN RAISE EXCEPTION 'No existe el producto "%"', p_producto; END IF;
    INSERT INTO detalle_pedido (id_pedido, id_producto, cantidad, observacion, hora_registro)
    VALUES (p_id_pedido, v_prod, p_cantidad, p_observacion, p_fecha)
    RETURNING id_detalle INTO v_id;
    RETURN v_id;
END $$;

CREATE OR REPLACE FUNCTION fn_estado_linea(p_id_detalle INT, p_estado TEXT)
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    UPDATE detalle_pedido SET estado_linea = upper(p_estado) WHERE id_detalle = p_id_detalle;
    IF NOT FOUND THEN RAISE EXCEPTION 'No existe la línea %', p_id_detalle; END IF;
END $$;

CREATE OR REPLACE FUNCTION fn_cerrar_pedido(p_id_pedido INT, p_fecha TIMESTAMPTZ DEFAULT now())
RETURNS NUMERIC LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    p_fecha := fn_fecha_operacion(p_fecha);
    UPDATE pedido SET estado_pedido = 'CERRADO', fecha_hora_cierre = p_fecha
     WHERE id_pedido = p_id_pedido AND estado_pedido = 'ABIERTO';
    IF NOT FOUND THEN RAISE EXCEPTION 'El pedido % no existe o no está ABIERTO', p_id_pedido; END IF;
    RETURN fn_total_pedido(p_id_pedido);        -- total a cobrar
END $$;

CREATE OR REPLACE FUNCTION fn_anular_pedido(
    p_id_pedido INT, p_dni_autoriza TEXT, p_motivo TEXT, p_fecha TIMESTAMPTZ DEFAULT now())
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_autoriza INT;
BEGIN
    v_autoriza := fn_empleado_sesion(p_dni_autoriza);
    p_fecha    := fn_fecha_operacion(p_fecha);
    UPDATE pedido
       SET estado_pedido = 'ANULADO',
           fecha_hora_cierre = coalesce(fecha_hora_cierre, p_fecha),
           id_anulado_por = v_autoriza,
           motivo_anulacion = p_motivo
     WHERE id_pedido = p_id_pedido AND estado_pedido IN ('ABIERTO','CERRADO');
    IF NOT FOUND THEN RAISE EXCEPTION 'El pedido % no existe o no se puede anular', p_id_pedido; END IF;
END $$;

CREATE OR REPLACE FUNCTION fn_registrar_cliente(
    p_tipo TEXT, p_numero TEXT, p_nombre TEXT, p_direccion TEXT DEFAULT NULL)
RETURNS INT LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_id INT;
BEGIN
    INSERT INTO cliente (tipo_documento, numero_documento, nombre_razon_social, direccion)
    VALUES (upper(p_tipo), upper(p_numero), p_nombre, p_direccion)
    ON CONFLICT (tipo_documento, numero_documento)
    DO UPDATE SET nombre_razon_social = EXCLUDED.nombre_razon_social,
                  direccion = coalesce(EXCLUDED.direccion, cliente.direccion)
    RETURNING id_cliente INTO v_id;
    RETURN v_id;
END $$;

CREATE OR REPLACE FUNCTION fn_abrir_caja(
    p_dni_cajero TEXT, p_monto_inicial NUMERIC, p_fecha TIMESTAMPTZ DEFAULT now())
RETURNS INT LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_id INT;
BEGIN
    INSERT INTO turno_caja (id_cajero, monto_inicial, fecha_apertura)
    VALUES (fn_empleado_sesion(p_dni_cajero), p_monto_inicial, fn_fecha_operacion(p_fecha))
    RETURNING id_turno INTO v_id;
    RETURN v_id;
END $$;

CREATE OR REPLACE FUNCTION fn_movimiento_caja(
    p_tipo TEXT, p_concepto TEXT, p_monto NUMERIC, p_fecha TIMESTAMPTZ DEFAULT now())
RETURNS INT LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_turno INT; v_id INT;
BEGIN
    p_fecha := fn_fecha_operacion(p_fecha);
    SELECT id_turno INTO v_turno FROM turno_caja WHERE fecha_cierre IS NULL;
    IF v_turno IS NULL THEN RAISE EXCEPTION 'No hay una caja abierta'; END IF;
    INSERT INTO movimiento_caja (id_turno, tipo, concepto, monto, fecha)
    VALUES (v_turno, upper(p_tipo), p_concepto, p_monto, p_fecha)
    RETURNING id_movimiento INTO v_id;
    RETURN v_id;
END $$;

-- Cierra la caja y devuelve la diferencia (contado - esperado)
CREATE OR REPLACE FUNCTION fn_cerrar_caja(
    p_monto_contado NUMERIC, p_observacion TEXT DEFAULT NULL, p_fecha TIMESTAMPTZ DEFAULT now())
RETURNS NUMERIC LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_turno INT; v_esperado NUMERIC;
BEGIN
    p_fecha := fn_fecha_operacion(p_fecha);
    SELECT id_turno INTO v_turno FROM turno_caja WHERE fecha_cierre IS NULL FOR UPDATE;
    IF v_turno IS NULL THEN RAISE EXCEPTION 'No hay una caja abierta'; END IF;
    SELECT t.monto_inicial
         + coalesce((SELECT sum(p.monto) FROM pago p
                       JOIN comprobante c USING (id_comprobante)
                       JOIN metodo_pago m USING (id_metodo)
                      WHERE c.id_turno = v_turno AND c.estado = 'EMITIDO' AND m.es_efectivo), 0)
         + coalesce((SELECT sum(CASE tipo WHEN 'INGRESO' THEN monto ELSE -monto END)
                       FROM movimiento_caja WHERE id_turno = v_turno), 0)
      INTO v_esperado
      FROM turno_caja t WHERE t.id_turno = v_turno;
    UPDATE turno_caja SET fecha_cierre = p_fecha, monto_contado = p_monto_contado,
                          observacion = p_observacion
     WHERE id_turno = v_turno;
    RETURN p_monto_contado - v_esperado;
END $$;

-- ---------------------------------------------------------------------
-- COBRAR: emite el comprobante, registra los pagos y marca PAGADO.
-- Todo ocurre en una sola transacción: o se hace completo o nada.
-- p_pagos ejemplo (pago mixto):
--   '[{"metodo":"Efectivo","monto":50,"recibido":100},
--     {"metodo":"Yape","monto":30,"operacion":"123456"}]'
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_cobrar(
    p_id_pedido INT, p_serie TEXT, p_pagos JSONB,
    p_id_cliente INT DEFAULT NULL, p_fecha TIMESTAMPTZ DEFAULT now())
RETURNS TEXT LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_turno INT; v_numero INT; v_comp INT; v_total NUMERIC; v_metodo INT; r JSONB;
BEGIN
    p_fecha := fn_fecha_operacion(p_fecha);
    PERFORM 1 FROM pedido WHERE id_pedido = p_id_pedido FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'No existe el pedido %', p_id_pedido; END IF;
    SELECT id_turno INTO v_turno FROM turno_caja WHERE fecha_cierre IS NULL;
    IF v_turno IS NULL THEN RAISE EXCEPTION 'No hay una caja abierta'; END IF;

    -- Correlativo sin saltos: si algo falla, el número se devuelve
    UPDATE serie_comprobante SET ultimo_numero = ultimo_numero + 1
     WHERE serie = p_serie AND activa
    RETURNING ultimo_numero INTO v_numero;
    IF v_numero IS NULL THEN RAISE EXCEPTION 'La serie % no existe o está inactiva', p_serie; END IF;

    INSERT INTO comprobante (id_pedido, serie, numero, id_cliente, id_turno, fecha_emision)
    VALUES (p_id_pedido, p_serie, v_numero, p_id_cliente, v_turno, p_fecha)
    RETURNING id_comprobante, total_pagar INTO v_comp, v_total;

    FOR r IN SELECT * FROM jsonb_array_elements(p_pagos) LOOP
        SELECT id_metodo INTO v_metodo FROM metodo_pago
         WHERE lower(nombre_metodo) = lower(r->>'metodo');
        IF v_metodo IS NULL THEN RAISE EXCEPTION 'Método de pago desconocido: %', r->>'metodo'; END IF;
        INSERT INTO pago (id_comprobante, id_metodo, monto, monto_recibido, nro_operacion)
        VALUES (v_comp, v_metodo,
                coalesce((r->>'monto')::NUMERIC, v_total),
                coalesce((r->>'recibido')::NUMERIC, (r->>'monto')::NUMERIC, v_total),
                r->>'operacion');
    END LOOP;

    UPDATE pedido SET estado_pedido = 'PAGADO' WHERE id_pedido = p_id_pedido;
    RETURN p_serie || '-' || lpad(v_numero::TEXT, 8, '0');
END $$;

-- Anula un comprobante (solo ADMIN, con la caja aún abierta).
-- El pedido vuelve a CERRADO para cobrarlo de nuevo o anularlo.
CREATE OR REPLACE FUNCTION fn_anular_comprobante(
    p_numero TEXT, p_dni_admin TEXT, p_motivo TEXT)
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE v_pedido INT; v_admin INT;
BEGIN
    v_admin := fn_empleado_sesion(p_dni_admin);
    UPDATE comprobante
       SET estado = 'ANULADO', fecha_anulacion = now(),
           id_anulado_por = v_admin,
           motivo_anulacion = p_motivo
     WHERE serie || '-' || lpad(numero::TEXT, 8, '0') = p_numero AND estado = 'EMITIDO'
    RETURNING id_pedido INTO v_pedido;
    IF v_pedido IS NULL THEN RAISE EXCEPTION 'No hay un comprobante vigente %', p_numero; END IF;
    UPDATE pedido SET estado_pedido = 'CERRADO' WHERE id_pedido = v_pedido;
END $$;

COMMIT;
