-- =====================================================================
-- 04. VISTAS (reportes de uso diario)
-- =====================================================================
BEGIN;

CREATE OR REPLACE VIEW vw_carta_disponible AS
SELECT c.nombre_categoria AS categoria, p.id_producto, p.nombre AS producto,
       p.descripcion, p.precio
  FROM producto p JOIN categoria c USING (id_categoria)
 WHERE p.disponible;

CREATE OR REPLACE VIEW vw_estado_mesas AS
SELECT m.numero_mesa, m.capacidad,
       CASE WHEN NOT m.operativa      THEN 'MANTENIMIENTO'
            WHEN p.id_pedido IS NULL  THEN 'LIBRE'
            WHEN p.estado_pedido = 'CERRADO' THEN 'POR COBRAR'
            ELSE 'OCUPADA' END AS estado,
       p.id_pedido
  FROM mesa m
  LEFT JOIN LATERAL (                       -- primero el abierto, si lo hay
        SELECT x.id_pedido, x.estado_pedido FROM pedido x
         WHERE x.id_mesa = m.id_mesa AND x.estado_pedido IN ('ABIERTO','CERRADO')
         ORDER BY x.estado_pedido, x.id_pedido DESC LIMIT 1) p ON TRUE;

CREATE OR REPLACE VIEW vw_detalle_pedido AS
SELECT d.id_detalle, pe.id_pedido, pe.fecha_hora_apertura, pe.estado_pedido,
       pe.tipo_pedido, m.numero_mesa, e.nombres || ' ' || e.apellidos AS mozo,
       c.nombre_categoria AS categoria, c.area_preparacion, pr.nombre AS producto,
       d.cantidad, d.precio_unitario, d.subtotal, d.estado_linea,
       d.hora_registro, d.observacion
  FROM detalle_pedido d
  JOIN pedido    pe ON pe.id_pedido    = d.id_pedido
  JOIN empleado  e  ON e.id_empleado   = pe.id_mozo
  JOIN producto  pr ON pr.id_producto  = d.id_producto
  JOIN categoria c  ON c.id_categoria  = pr.id_categoria
  LEFT JOIN mesa m  ON m.id_mesa       = pe.id_mesa;     -- "para llevar" no tiene mesa

CREATE OR REPLACE VIEW vw_comanda AS
SELECT area_preparacion, id_detalle, id_pedido, numero_mesa, tipo_pedido, producto,
       cantidad, observacion, estado_linea, hora_registro
  FROM vw_detalle_pedido
 WHERE estado_pedido = 'ABIERTO' AND estado_linea IN ('PENDIENTE','EN_PREPARACION','LISTO')
 ORDER BY area_preparacion, hora_registro, id_detalle;

CREATE OR REPLACE VIEW vw_total_pedido AS
SELECT pe.id_pedido, pe.tipo_pedido, m.numero_mesa,
       e.nombres || ' ' || e.apellidos AS mozo, pe.estado_pedido,
       count(d.id_detalle)                AS lineas,
       coalesce(sum(d.cantidad), 0)       AS unidades,
       coalesce(sum(d.subtotal), 0)       AS total
  FROM pedido pe
  JOIN empleado e ON e.id_empleado = pe.id_mozo
  LEFT JOIN mesa m ON m.id_mesa = pe.id_mesa
  LEFT JOIN detalle_pedido d ON d.id_pedido = pe.id_pedido AND d.estado_linea <> 'ANULADO'
 GROUP BY pe.id_pedido, m.numero_mesa, e.nombres, e.apellidos;

CREATE OR REPLACE VIEW vw_comprobante_detallado AS
SELECT co.serie || '-' || lpad(co.numero::TEXT, 8, '0') AS numero_comprobante,
       s.tipo_comprobante, co.fecha_emision, co.estado, co.id_pedido, m.numero_mesa,
       e.nombres || ' ' || e.apellidos AS mozo,
       cl.numero_documento, cl.nombre_razon_social AS cliente,
       co.valor_venta, co.tasa_igv, co.igv, co.total_pagar,
       pg.metodos_pago, pg.monto_recibido, pg.vuelto
  FROM comprobante co
  JOIN serie_comprobante s ON s.serie = co.serie
  JOIN pedido pe           ON pe.id_pedido = co.id_pedido
  JOIN empleado e          ON e.id_empleado = pe.id_mozo
  LEFT JOIN mesa m         ON m.id_mesa = pe.id_mesa
  LEFT JOIN cliente cl     ON cl.id_cliente = co.id_cliente
  LEFT JOIN LATERAL (
        SELECT string_agg(mp.nombre_metodo, ' + ' ORDER BY p.id_pago) AS metodos_pago,
               sum(p.monto_recibido) AS monto_recibido, sum(p.vuelto) AS vuelto
          FROM pago p JOIN metodo_pago mp USING (id_metodo)
         WHERE p.id_comprobante = co.id_comprobante) pg ON TRUE;

CREATE OR REPLACE VIEW vw_caja_diaria AS
SELECT (co.fecha_emision AT TIME ZONE 'America/Lima')::DATE AS fecha,
       mp.nombre_metodo AS metodo_pago,
       count(DISTINCT co.id_comprobante) AS comprobantes,
       sum(p.monto) AS total_cobrado
  FROM pago p
  JOIN comprobante co ON co.id_comprobante = p.id_comprobante AND co.estado = 'EMITIDO'
  JOIN metodo_pago mp ON mp.id_metodo = p.id_metodo
 GROUP BY 1, mp.nombre_metodo;

CREATE OR REPLACE VIEW vw_arqueo_caja AS
SELECT t.id_turno, e.nombres || ' ' || e.apellidos AS cajero,
       t.fecha_apertura, t.fecha_cierre, t.monto_inicial,
       v.ventas_efectivo, mv.ingresos, mv.egresos,
       t.monto_inicial + v.ventas_efectivo + mv.ingresos - mv.egresos AS efectivo_esperado,
       t.monto_contado,
       t.monto_contado - (t.monto_inicial + v.ventas_efectivo + mv.ingresos - mv.egresos) AS diferencia
  FROM turno_caja t
  JOIN empleado e ON e.id_empleado = t.id_cajero
 CROSS JOIN LATERAL (
       SELECT coalesce(sum(p.monto), 0)::NUMERIC(10,2) AS ventas_efectivo
         FROM comprobante c
         JOIN pago p USING (id_comprobante)
         JOIN metodo_pago m USING (id_metodo)
        WHERE c.id_turno = t.id_turno AND c.estado = 'EMITIDO' AND m.es_efectivo) v
 CROSS JOIN LATERAL (
       SELECT coalesce(sum(monto) FILTER (WHERE tipo = 'INGRESO'), 0)::NUMERIC(10,2) AS ingresos,
              coalesce(sum(monto) FILTER (WHERE tipo = 'EGRESO'),  0)::NUMERIC(10,2) AS egresos
         FROM movimiento_caja x WHERE x.id_turno = t.id_turno) mv;

COMMIT;
