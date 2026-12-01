-- =====================================================================
-- 03. DATOS DE PRUEBA (ficticios): sábado 14 y domingo 15/11/2026
-- La operación se carga usando las mismas funciones que usará el personal.
-- Ejecutar UNA sola vez, completo.
-- =====================================================================
BEGIN;
SET LOCAL timezone TO 'America/Lima';

INSERT INTO negocio (nombre_comercial, regimen_igv)
VALUES ('Recreo Turístico La Selva del Prado', 'GENERAL');
-- IMPORTANTE: si el negocio es MYPE y cumple los requisitos de la Ley 31556:
-- UPDATE negocio SET regimen_igv = 'MYPE_RESTAURANTE';

-- Tasa total (IGV + IPM) por fecha de vigencia
INSERT INTO tasa_igv (regimen, vigente_desde, tasa) VALUES
('GENERAL',          '2011-03-01', 0.1800),
('MYPE_RESTAURANTE', '2026-01-01', 0.1050),
('MYPE_RESTAURANTE', '2027-01-01', 0.1500),
('MYPE_RESTAURANTE', '2028-01-01', 0.1800);

INSERT INTO empleado (dni, nombres, apellidos, telefono, rol) VALUES
('45873211', 'Luis',    'Tuanama Shupingahua', '942318756', 'MOZO'),
('47120938', 'Rosa',    'Pinedo Ríos',         '951742380', 'MOZO'),
('70945126', 'Jhon',    'Saavedra Tapullima',  '963507114', 'MOZO'),
('72658304', 'Karina',  'Flores Vásquez',      NULL,        'MOZO'),
('40000001', 'Anthony', 'Administrador',       NULL,        'ADMIN'),   -- cambiar por tus datos
('40000002', 'Cajera',  'De Prueba',           NULL,        'CAJERO'),
('40000003', 'Cocinero','De Prueba',           NULL,        'COCINA');

INSERT INTO mesa (numero_mesa, capacidad, operativa) VALUES
(1,4,TRUE),(2,4,TRUE),(3,6,TRUE),(4,6,TRUE),(5,8,TRUE),(6,2,TRUE),(7,10,TRUE),(8,4,FALSE);

INSERT INTO categoria (nombre_categoria, area_preparacion) VALUES
('Platos Típicos','COCINA'), ('Bebidas','BAR');

INSERT INTO metodo_pago (nombre_metodo, es_efectivo) VALUES
('Efectivo',TRUE), ('Yape',FALSE), ('Tarjeta',FALSE);

INSERT INTO serie_comprobante (serie, tipo_comprobante) VALUES
('B001','BOLETA'), ('F001','FACTURA');

-- El juane empieza en S/ 20.00 (precio del sábado)
INSERT INTO producto (id_categoria, nombre, descripcion, precio) VALUES
(1,'Juane de gallina','Arroz con gallina y huevo envuelto en hoja de bijao',20.00),
(1,'Tacacho con cecina','Plátano asado majado con cecina y chorizo',28.00),
(1,'Patarashca de doncella','Pescado asado en hoja de bijao con sacha culantro',35.00),
(1,'Inchicapi de gallina','Sopa de gallina con maní, yuca y sacha culantro',20.00),
(1,'Cecina con patacones','Cecina frita con patacones y ensalada de cocona',25.00),
(1,'Paiche a la loretana','Filete de paiche frito con yuca y ají de cocona',38.00),
(1,'Arroz chaufa de cecina','Chaufa regional con cecina y maduro frito',24.00),
(1,'Timbuche de pescado','Caldo concentrado de pescado de río',26.00),
(2,'Jarra de aguajina','Refresco de aguaje, 1 litro',12.00),
(2,'Jarra de camu camu','Refresco de camu camu, 1 litro',12.00),
(2,'Jarra de cocona','Refresco de cocona, 1 litro',10.00),
(2,'Gaseosa 1.5 L','Gaseosa familiar helada',9.00),
(2,'Cerveza 620 ml','Cerveza helada en botella',10.00),
(2,'Masato (vaso)','Bebida tradicional de yuca fermentada',5.00);

DO $$
DECLARE
    p INT; cli1 INT; cli2 INT;
    LUIS CONSTANT TEXT := '45873211';
    ROSA CONSTANT TEXT := '47120938';
    JHON CONSTANT TEXT := '70945126';
    CAJA CONSTANT TEXT := '40000002';
BEGIN
    -- Clientes ficticios para las dos facturas
    cli1 := fn_registrar_cliente('RUC','20999999991','Empresa de Prueba Uno S.A.C.','Dirección de prueba 100');
    cli2 := fn_registrar_cliente('RUC','20999999982','Empresa de Prueba Dos E.I.R.L.','Dirección de prueba 200');

    -- ================= SÁBADO 14/11/2026 =================
    PERFORM fn_abrir_caja(CAJA, 100.00, '2026-11-14 11:00');

    p := fn_abrir_pedido(1, LUIS, '2026-11-14 12:10');
    PERFORM fn_agregar_producto(p,'Juane de gallina',2,NULL,'2026-11-14 12:12');
    PERFORM fn_agregar_producto(p,'Tacacho con cecina',1,'Cecina bien frita','2026-11-14 12:12');
    PERFORM fn_agregar_producto(p,'Jarra de aguajina',1,NULL,'2026-11-14 12:13');
    PERFORM fn_cerrar_pedido(p,'2026-11-14 13:25');
    PERFORM fn_cobrar(p,'B001','[{"metodo":"Efectivo","monto":80,"recibido":100}]',NULL,'2026-11-14 13:25');

    p := fn_abrir_pedido(2, ROSA, '2026-11-14 12:30');
    PERFORM fn_agregar_producto(p,'Patarashca de doncella',1,NULL,'2026-11-14 12:33');
    PERFORM fn_agregar_producto(p,'Timbuche de pescado',1,'Sin ají','2026-11-14 12:33');
    PERFORM fn_agregar_producto(p,'Jarra de camu camu',1,'Poco hielo','2026-11-14 12:34');
    PERFORM fn_cerrar_pedido(p,'2026-11-14 13:40');
    PERFORM fn_cobrar(p,'B001','[{"metodo":"Yape"}]',NULL,'2026-11-14 13:40');

    p := fn_abrir_pedido(4, LUIS, '2026-11-14 13:05');
    PERFORM fn_agregar_producto(p,'Cecina con patacones',3,NULL,'2026-11-14 13:08');
    PERFORM fn_agregar_producto(p,'Inchicapi de gallina',2,NULL,'2026-11-14 13:08');
    PERFORM fn_agregar_producto(p,'Cerveza 620 ml',2,'Bien heladas','2026-11-14 13:09');
    PERFORM fn_agregar_producto(p,'Gaseosa 1.5 L',1,NULL,'2026-11-14 13:40');
    PERFORM fn_cerrar_pedido(p,'2026-11-14 14:30');
    PERFORM fn_cobrar(p,'F001','[{"metodo":"Tarjeta"}]',cli1,'2026-11-14 14:30');

    p := fn_abrir_pedido(6, JHON, '2026-11-14 13:20');
    PERFORM fn_agregar_producto(p,'Juane de gallina',1,NULL,'2026-11-14 13:22');
    PERFORM fn_anular_pedido(p, CAJA, 'El cliente se retiró','2026-11-14 13:35');

    p := fn_abrir_pedido(7, JHON, '2026-11-14 13:45');
    PERFORM fn_agregar_producto(p,'Juane de gallina',4,NULL,'2026-11-14 13:48');
    PERFORM fn_agregar_producto(p,'Paiche a la loretana',2,NULL,'2026-11-14 13:48');
    PERFORM fn_agregar_producto(p,'Tacacho con cecina',2,'Uno sin chorizo','2026-11-14 13:49');
    PERFORM fn_agregar_producto(p,'Jarra de aguajina',2,NULL,'2026-11-14 13:50');
    PERFORM fn_agregar_producto(p,'Cerveza 620 ml',3,NULL,'2026-11-14 14:35');
    PERFORM fn_cerrar_pedido(p,'2026-11-14 15:50');
    PERFORM fn_cobrar(p,'B001','[{"metodo":"Efectivo","monto":266,"recibido":300}]',NULL,'2026-11-14 15:50');

    PERFORM fn_movimiento_caja('EGRESO','Compra de hielo',20.00,'2026-11-14 16:00');
    -- Esperado en efectivo: 100 + 80 + 266 - 20 = 426
    PERFORM fn_cerrar_caja(426.00,'Caja cuadrada','2026-11-14 18:00');

    -- Cambios en la carta antes del domingo
    UPDATE producto SET precio = 22.00     WHERE nombre = 'Juane de gallina';
    UPDATE producto SET disponible = FALSE WHERE nombre = 'Timbuche de pescado';
    -- El trigger anota la hora real de la carga; se ajusta a la fecha simulada.
    UPDATE historial_precio SET fecha_cambio = '2026-11-14 18:30';

    -- ================= DOMINGO 15/11/2026 =================
    PERFORM fn_abrir_caja(CAJA, 100.00, '2026-11-15 11:00');

    p := fn_abrir_pedido(1, ROSA, '2026-11-15 12:00');
    PERFORM fn_agregar_producto(p,'Juane de gallina',2,NULL,'2026-11-15 12:03');
    PERFORM fn_agregar_producto(p,'Jarra de cocona',1,NULL,'2026-11-15 12:03');
    PERFORM fn_cerrar_pedido(p,'2026-11-15 13:05');
    PERFORM fn_cobrar(p,'B001','[{"metodo":"Efectivo","monto":54,"recibido":60}]',NULL,'2026-11-15 13:05');

    p := fn_abrir_pedido(2, LUIS, '2026-11-15 12:40');
    PERFORM fn_agregar_producto(p,'Arroz chaufa de cecina',1,NULL,'2026-11-15 12:43');
    PERFORM fn_agregar_producto(p,'Patarashca de doncella',1,'Para compartir','2026-11-15 12:43');
    PERFORM fn_agregar_producto(p,'Jarra de camu camu',1,NULL,'2026-11-15 12:44');
    PERFORM fn_cerrar_pedido(p,'2026-11-15 14:00');
    PERFORM fn_cobrar(p,'B001','[{"metodo":"Yape"}]',NULL,'2026-11-15 14:00');

    p := fn_abrir_pedido(4, JHON, '2026-11-15 13:10');
    PERFORM fn_agregar_producto(p,'Paiche a la loretana',2,NULL,'2026-11-15 13:13');
    PERFORM fn_agregar_producto(p,'Cecina con patacones',2,NULL,'2026-11-15 13:13');
    PERFORM fn_agregar_producto(p,'Gaseosa 1.5 L',1,NULL,'2026-11-15 13:14');
    PERFORM fn_agregar_producto(p,'Cerveza 620 ml',2,NULL,'2026-11-15 13:55');
    PERFORM fn_cerrar_pedido(p,'2026-11-15 14:45');
    PERFORM fn_cobrar(p,'F001','[{"metodo":"Tarjeta"}]',cli2,'2026-11-15 14:45');

    -- Pidió la cuenta, falta cobrar
    p := fn_abrir_pedido(5, ROSA, '2026-11-15 13:30');
    PERFORM fn_agregar_producto(p,'Tacacho con cecina',3,NULL,'2026-11-15 13:33');
    PERFORM fn_agregar_producto(p,'Inchicapi de gallina',2,NULL,'2026-11-15 13:33');
    PERFORM fn_agregar_producto(p,'Jarra de aguajina',2,NULL,'2026-11-15 13:34');
    PERFORM fn_cerrar_pedido(p,'2026-11-15 15:00');

    -- Mesa todavía consumiendo
    p := fn_abrir_pedido(3, LUIS, '2026-11-15 14:20');
    PERFORM fn_agregar_producto(p,'Juane de gallina',2,NULL,'2026-11-15 14:23');
    PERFORM fn_agregar_producto(p,'Jarra de cocona',1,'Sin azúcar','2026-11-15 14:23');

    -- En los pedidos pagados la comida ya fue entregada
    UPDATE detalle_pedido d SET estado_linea = 'ENTREGADO'
      FROM pedido pe
     WHERE pe.id_pedido = d.id_pedido AND pe.estado_pedido IN ('PAGADO','CERRADO');
END $$;

COMMIT;
