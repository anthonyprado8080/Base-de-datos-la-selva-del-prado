-- =====================================================================
-- 07. PRUEBAS AUTOMÁTICAS (ejecutar después de 06_seguridad.sql)
-- Ejecutar TODO el archivo (F5). Cada prueba se deshace sola:
-- no modifica los datos. El resultado esperado es "OK" en todas.
-- Requiere los datos de 03_datos.sql sin cambios posteriores.
-- =====================================================================
DROP TABLE IF EXISTS pg_temp.resultado;
CREATE TEMP TABLE resultado (n SERIAL, prueba TEXT, resultado TEXT, mensaje TEXT);

CREATE OR REPLACE FUNCTION pg_temp.probar(p_prueba TEXT, p_sql TEXT, p_debe_fallar BOOLEAN DEFAULT TRUE)
RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE v_msg TEXT; v_fallo BOOLEAN := FALSE;
BEGIN
    BEGIN
        EXECUTE p_sql;
        SET CONSTRAINTS ALL IMMEDIATE;
        RAISE EXCEPTION USING ERRCODE = 'ZZ999';      -- deshace la prueba
    EXCEPTION
        WHEN SQLSTATE 'ZZ999' THEN v_msg := 'La operación fue aceptada';
        WHEN OTHERS THEN v_fallo := TRUE; v_msg := SQLERRM;
    END;
    SET CONSTRAINTS ALL DEFERRED;
    INSERT INTO resultado (prueba, resultado, mensaje)
    VALUES (p_prueba, CASE WHEN v_fallo = p_debe_fallar THEN 'OK' ELSE 'FALLA' END, v_msg);
END $$;

-- Arma una prueba que se ejecuta como un empleado con sesión propia:
-- crea un usuario temporal con el rol indicado, lo vincula al DNI y cambia de sesión.
-- Todo se deshace al terminar la prueba (el usuario temporal no queda creado).
CREATE OR REPLACE FUNCTION pg_temp.como(p_dni TEXT, p_rol TEXT, p_sql TEXT)
RETURNS TEXT LANGUAGE sql AS $fn$
SELECT format($f$DO $x$ BEGIN
    CREATE ROLE prueba_sesion NOLOGIN IN ROLE %I;
    UPDATE empleado SET usuario_bd = 'prueba_sesion' WHERE dni = %L;
    SET LOCAL SESSION AUTHORIZATION prueba_sesion;
    %s;
END $x$ $f$, p_rol, p_dni, p_sql);
$fn$;

DO $do$
BEGIN
-- ---------- Operaciones que DEBEN rechazarse ----------
PERFORM pg_temp.probar('Dos cuentas en la misma mesa', $$SELECT fn_abrir_pedido(3,'47120938')$$);
PERFORM pg_temp.probar('Pedido en mesa en mantenimiento', $$SELECT fn_abrir_pedido(8,'47120938')$$);
PERFORM pg_temp.probar('Cocinero abriendo pedido', $$SELECT fn_abrir_pedido(1,'40000003')$$);
PERFORM pg_temp.probar('Producto no disponible', $$SELECT fn_agregar_producto(10,'Timbuche de pescado',1)$$);
PERFORM pg_temp.probar('Cantidad cero', $$SELECT fn_agregar_producto(10,'Masato (vaso)',0)$$);
PERFORM pg_temp.probar('Producto duplicado con otras mayúsculas', $$INSERT INTO producto(id_categoria,nombre,precio) VALUES (1,'JUANE DE GALLINA',10)$$);
PERFORM pg_temp.probar('Agregar a pedido pagado', $$SELECT fn_agregar_producto(1,'Masato (vaso)',1)$$);
PERFORM pg_temp.probar('Borrar líneas de pedido pagado', $$DELETE FROM detalle_pedido WHERE id_pedido = 1$$);
PERFORM pg_temp.probar('Cambiar precio de una venta', $$UPDATE detalle_pedido SET precio_unitario = 1 WHERE id_pedido = 10$$);
PERFORM pg_temp.probar('Reabrir pedido pagado', $$UPDATE pedido SET estado_pedido='ABIERTO', fecha_hora_cierre=NULL WHERE id_pedido=1$$);
PERFORM pg_temp.probar('Marcar PAGADO sin comprobante', $$UPDATE pedido SET estado_pedido='PAGADO' WHERE id_pedido=9$$);
PERFORM pg_temp.probar('Cobrar pedido abierto', $$SELECT fn_cobrar(10,'B001','[{"metodo":"Yape"}]')$$);
PERFORM pg_temp.probar('Pago incompleto', $$SELECT fn_cobrar(9,'B001','[{"metodo":"Efectivo","monto":100}]')$$);
PERFORM pg_temp.probar('Pago mayor que el total', $$SELECT fn_cobrar(9,'B001','[{"metodo":"Efectivo","monto":200}]')$$);
PERFORM pg_temp.probar('Recibe menos de lo que paga', $$SELECT fn_cobrar(9,'B001','[{"metodo":"Efectivo","monto":148,"recibido":100}]')$$);
PERFORM pg_temp.probar('Yape con vuelto', $$SELECT fn_cobrar(9,'B001','[{"metodo":"Yape","monto":148,"recibido":200}]')$$);
PERFORM pg_temp.probar('Factura sin RUC', $$SELECT fn_cobrar(9,'F001','[{"metodo":"Yape"}]')$$);
PERFORM pg_temp.probar('Boleta mayor a S/700 sin cliente', $q$DO $x$ BEGIN
    PERFORM fn_agregar_producto(10,'Paiche a la loretana',20); PERFORM fn_cerrar_pedido(10);
    PERFORM fn_cobrar(10,'B001','[{"metodo":"Yape"}]'); END $x$$q$);
PERFORM pg_temp.probar('Comprobante insertado a mano sin pagos', $$INSERT INTO comprobante(id_pedido,serie,numero,id_turno) VALUES (9,'B001',99,2)$$);
PERFORM pg_temp.probar('Borrar comprobante', $$DELETE FROM comprobante WHERE id_comprobante = 1$$);
PERFORM pg_temp.probar('Editar un pago', $$UPDATE pago SET monto = 1$$);
PERFORM pg_temp.probar('Anular comprobante de caja cerrada', $$SELECT fn_anular_comprobante('B001-00000001','40000001','prueba')$$);
PERFORM pg_temp.probar('Abrir una segunda caja', $$SELECT fn_abrir_caja('40000002',50)$$);
PERFORM pg_temp.probar('Modificar turno cerrado', $$UPDATE turno_caja SET monto_contado = 0 WHERE id_turno = 1$$);
PERFORM pg_temp.probar('Cajero anulando comprobante', $$SELECT fn_anular_comprobante('B001-00000004','40000002','prueba')$$);
PERFORM pg_temp.probar('Cerrar pedido vacío', $$SELECT fn_cerrar_pedido(fn_abrir_pedido(1,'47120938'))$$);

PERFORM pg_temp.probar('Abrir pedido en mesa por cobrar', $$SELECT fn_abrir_pedido(5,'47120938')$$);

-- ---------- Operaciones que DEBEN funcionar ----------
PERFORM pg_temp.probar('Anular comprobante con la mesa ya reocupada', $q$DO $x$ BEGIN
    PERFORM fn_abrir_pedido(1,'47120938');
    PERFORM fn_anular_comprobante('B001-00000004','40000001','Corrección'); END $x$$q$, FALSE);
PERFORM pg_temp.probar('Cobro con pago mixto', $$SELECT fn_cobrar(9,'B001',
    '[{"metodo":"Efectivo","monto":100,"recibido":100},{"metodo":"Yape","monto":48}]')$$, FALSE);
PERFORM pg_temp.probar('Pedido para llevar', $$SELECT fn_agregar_producto(fn_abrir_pedido(NULL,'45873211'),'Masato (vaso)',2)$$, FALSE);
PERFORM pg_temp.probar('Anular comprobante y volver a cobrar', $q$DO $x$ BEGIN
    PERFORM fn_anular_comprobante('B001-00000004','40000001','Método equivocado');
    PERFORM fn_cobrar(6,'B001','[{"metodo":"Yape"}]'); END $x$$q$, FALSE);
PERFORM pg_temp.probar('Cerrar caja del domingo', $$SELECT fn_cerrar_caja(154)$$, FALSE);

-- ---------- Identidad y permisos del personal ----------
PERFORM pg_temp.probar('Línea con hora anterior a la apertura',
    $$SELECT fn_agregar_producto(10,'Masato (vaso)',1,NULL,'2026-11-15 10:00')$$);
PERFORM pg_temp.probar('Mozo abriendo pedido con el DNI de otro mozo',
    pg_temp.como('47120938','rol_selva_mozo', $$PERFORM fn_abrir_pedido(1,'45873211')$$));
PERFORM pg_temp.probar('Mozo registrando con otra fecha',
    pg_temp.como('47120938','rol_selva_mozo', $$PERFORM fn_abrir_pedido(1,NULL,'2026-11-01 12:00')$$));
PERFORM pg_temp.probar('Mozo leyendo la tabla de pagos',
    pg_temp.como('47120938','rol_selva_mozo', $$PERFORM * FROM pago$$));
PERFORM pg_temp.probar('Mozo intentando cobrar',
    pg_temp.como('47120938','rol_selva_mozo', $$PERFORM fn_cobrar(9,'B001','[{"metodo":"Yape"}]')$$));
PERFORM pg_temp.probar('Usuario sin empleado vinculado',
    pg_temp.como(NULL,'rol_selva_mozo', $$PERFORM fn_abrir_pedido(1,NULL)$$));
PERFORM pg_temp.probar('Cajero anulando pedido a nombre de otro',
    pg_temp.como('40000002','rol_selva_cajero', $$PERFORM fn_anular_pedido(10,'40000001','prueba')$$));
PERFORM pg_temp.probar('Mozo con su propio usuario abre pedido',
    pg_temp.como('47120938','rol_selva_mozo',
        $$PERFORM fn_agregar_producto(fn_abrir_pedido(1,NULL),'Masato (vaso)',1)$$), FALSE);
PERFORM pg_temp.probar('Cajero con su usuario cobra el pedido 9',
    pg_temp.como('40000002','rol_selva_cajero',
        $$PERFORM fn_cobrar(9,'B001','[{"metodo":"Efectivo","monto":148,"recibido":150}]')$$), FALSE);
PERFORM pg_temp.probar('Cocina avanza una línea a EN_PREPARACION',
    pg_temp.como('40000003','rol_selva_cocina',
        $$PERFORM fn_estado_linea((SELECT min(id_detalle) FROM vw_comanda),'EN_PREPARACION')$$), FALSE);

-- ---------- Aplicación web (rol_selva_app) ----------
PERFORM pg_temp.probar('Aplicación web registrando con otra fecha', $q$DO $x$ BEGIN
    CREATE ROLE prueba_app NOLOGIN IN ROLE rol_selva_app;
    SET LOCAL SESSION AUTHORIZATION prueba_app;
    PERFORM fn_abrir_pedido(1,'45873211','2026-11-01 12:00'); END $x$$q$);
PERFORM pg_temp.probar('Aplicación web con un DNI inexistente', $q$DO $x$ BEGIN
    CREATE ROLE prueba_app NOLOGIN IN ROLE rol_selva_app;
    SET LOCAL SESSION AUTHORIZATION prueba_app;
    PERFORM fn_abrir_pedido(1,'99999999'); END $x$$q$);
PERFORM pg_temp.probar('Aplicación web abre pedido con el DNI del mozo', $q$DO $x$ BEGIN
    CREATE ROLE prueba_app NOLOGIN IN ROLE rol_selva_app;
    SET LOCAL SESSION AUTHORIZATION prueba_app;
    PERFORM fn_agregar_producto(fn_abrir_pedido(1,'45873211'),'Masato (vaso)',1); END $x$$q$, FALSE);
END $do$;

-- Comprobaciones de consistencia sobre los datos reales
INSERT INTO resultado (prueba, resultado, mensaje)
SELECT 'Comprobantes cuadran con el detalle',
       CASE WHEN count(*) = 0 THEN 'OK' ELSE 'FALLA' END, count(*) || ' diferencias'
  FROM comprobante c WHERE c.estado='EMITIDO' AND c.total_pagar <> fn_total_pedido(c.id_pedido);
INSERT INTO resultado (prueba, resultado, mensaje)
SELECT 'Pagos cuadran con comprobantes',
       CASE WHEN count(*) = 0 THEN 'OK' ELSE 'FALLA' END, count(*) || ' diferencias'
  FROM comprobante c WHERE c.estado='EMITIDO'
   AND c.total_pagar <> (SELECT coalesce(sum(monto),0) FROM pago p WHERE p.id_comprobante=c.id_comprobante);
INSERT INTO resultado (prueba, resultado, mensaje)
SELECT 'Venta total del fin de semana = 843.00',
       CASE WHEN sum(total_pagar) = 843 THEN 'OK' ELSE 'FALLA' END, 'S/ ' || sum(total_pagar)
  FROM comprobante WHERE estado='EMITIDO';

SELECT * FROM resultado ORDER BY n;
