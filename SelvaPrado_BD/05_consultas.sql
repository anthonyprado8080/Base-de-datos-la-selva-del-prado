-- =====================================================================
-- 05. CONSULTAS CON JOIN Y CÁLCULOS
-- En pgAdmin: seleccionar UNA consulta con el mouse y presionar F5.
-- =====================================================================

-- J1. INNER JOIN: pedidos de salón con mesa y mozo
SELECT pe.id_pedido, pe.fecha_hora_apertura, m.numero_mesa,
       e.nombres || ' ' || e.apellidos AS mozo, pe.estado_pedido
  FROM pedido pe
 INNER JOIN mesa m     ON m.id_mesa = pe.id_mesa
 INNER JOIN empleado e ON e.id_empleado = pe.id_mozo
 ORDER BY pe.id_pedido;

-- J2. INNER JOIN: comanda del pedido 5
SELECT c.nombre_categoria AS categoria, pr.nombre AS producto, d.cantidad,
       d.precio_unitario, d.subtotal, d.observacion
  FROM detalle_pedido d
 INNER JOIN producto pr ON pr.id_producto = d.id_producto
 INNER JOIN categoria c ON c.id_categoria = pr.id_categoria
 WHERE d.id_pedido = 5
 ORDER BY d.id_detalle;

-- J3. LEFT JOIN: pedidos sin comprobante vigente
SELECT pe.id_pedido, m.numero_mesa, pe.estado_pedido
  FROM pedido pe
  LEFT JOIN mesa m ON m.id_mesa = pe.id_mesa
  LEFT JOIN comprobante co ON co.id_pedido = pe.id_pedido AND co.estado = 'EMITIDO'
 WHERE co.id_comprobante IS NULL
 ORDER BY pe.id_pedido;

-- J4. LEFT JOIN: productos que nunca se vendieron
SELECT pr.id_producto, pr.nombre, pr.precio
  FROM producto pr
  LEFT JOIN detalle_pedido d ON d.id_producto = pr.id_producto
 WHERE d.id_detalle IS NULL
 ORDER BY pr.id_producto;

-- J5. LEFT JOIN + GROUP BY: pedidos por mozo (incluye los que tienen 0)
SELECT e.nombres || ' ' || e.apellidos AS mozo, count(pe.id_pedido) AS pedidos_atendidos
  FROM empleado e
  LEFT JOIN pedido pe ON pe.id_mozo = e.id_empleado
 WHERE e.rol = 'MOZO'
 GROUP BY e.id_empleado
 ORDER BY pedidos_atendidos DESC, mozo;

-- J6. JOIN encadenado: comprobantes, cliente y forma de pago
SELECT co.serie, co.numero, cl.nombre_razon_social AS cliente,
       mp.nombre_metodo AS metodo_pago, p.monto
  FROM comprobante co
 INNER JOIN pago p         ON p.id_comprobante = co.id_comprobante
 INNER JOIN metodo_pago mp ON mp.id_metodo = p.id_metodo
  LEFT JOIN cliente cl     ON cl.id_cliente = co.id_cliente
 ORDER BY co.fecha_emision;

-- J7. Ventas hechas a un precio distinto del actual
SELECT d.id_pedido, d.hora_registro::DATE AS fecha, pr.nombre AS producto,
       d.precio_unitario AS precio_vendido, pr.precio AS precio_actual
  FROM detalle_pedido d
 INNER JOIN producto pr ON pr.id_producto = d.id_producto
 WHERE d.precio_unitario <> pr.precio
 ORDER BY d.id_pedido;

-- J8. RIGHT JOIN: pedidos recibidos por cada mesa
SELECT m.numero_mesa, m.capacidad, count(pe.id_pedido) AS pedidos_recibidos
  FROM pedido pe
 RIGHT JOIN mesa m ON m.id_mesa = pe.id_mesa
 GROUP BY m.id_mesa
 ORDER BY m.numero_mesa;

-- C1. Multiplicación: importe de cada línea del pedido 1
SELECT pr.nombre AS producto, d.cantidad, d.precio_unitario,
       d.cantidad * d.precio_unitario AS importe_calculado, d.subtotal
  FROM detalle_pedido d JOIN producto pr USING (id_producto)
 WHERE d.id_pedido = 1
 ORDER BY d.id_detalle;

-- C2. Suma: total de cada pedido
SELECT id_pedido, estado_pedido, unidades, total FROM vw_total_pedido ORDER BY id_pedido;

-- C3. Suma: venta cobrada por día
SELECT fecha, sum(total_cobrado) AS venta_del_dia FROM vw_caja_diaria
 GROUP BY fecha ORDER BY fecha;

-- C4. Resta: vuelto de los pagos en efectivo
SELECT co.serie || '-' || lpad(co.numero::TEXT, 8, '0') AS comprobante,
       p.monto, p.monto_recibido,
       p.monto_recibido - p.monto AS vuelto_calculado, p.vuelto
  FROM pago p JOIN comprobante co USING (id_comprobante)
 WHERE p.vuelto > 0
 ORDER BY co.fecha_emision;

-- C5. División y resta: desglose del IGV con la tasa guardada en cada comprobante
SELECT numero_comprobante, total_pagar, tasa_igv,
       round(total_pagar / (1 + tasa_igv), 2)               AS valor_venta,
       total_pagar - round(total_pagar / (1 + tasa_igv), 2) AS igv
  FROM vw_comprobante_detallado WHERE estado = 'EMITIDO' ORDER BY fecha_emision;

-- C6. División: ticket promedio
SELECT sum(total_pagar) AS venta_total, count(*) AS comprobantes,
       round(sum(total_pagar) / nullif(count(*), 0), 2) AS ticket_promedio
  FROM comprobante WHERE estado = 'EMITIDO';

-- C7. Porcentaje por método de pago (función de ventana)
SELECT mp.nombre_metodo AS metodo_pago, sum(p.monto) AS total_cobrado,
       round(sum(p.monto) * 100 / sum(sum(p.monto)) OVER (), 2) AS porcentaje
  FROM pago p
  JOIN comprobante co USING (id_comprobante)
  JOIN metodo_pago mp USING (id_metodo)
 WHERE co.estado = 'EMITIDO'
 GROUP BY mp.nombre_metodo
 ORDER BY total_cobrado DESC;

-- C8. Resta de fechas: minutos de atención
SELECT pe.id_pedido,
       round(extract(EPOCH FROM pe.fecha_hora_cierre - pe.fecha_hora_apertura) / 60) AS minutos,
       co.total_pagar
  FROM pedido pe JOIN comprobante co ON co.id_pedido = pe.id_pedido AND co.estado = 'EMITIDO'
 ORDER BY pe.id_pedido;

-- C9. Ventas por mozo
SELECT e.nombres || ' ' || e.apellidos AS mozo, count(*) AS pedidos_cobrados,
       sum(co.total_pagar) AS venta, round(avg(co.total_pagar), 2) AS ticket_promedio
  FROM comprobante co
  JOIN pedido pe USING (id_pedido)
  JOIN empleado e ON e.id_empleado = pe.id_mozo
 WHERE co.estado = 'EMITIDO'
 GROUP BY e.id_empleado
 ORDER BY venta DESC;

-- C10. Top 5 productos por ingreso (con empates)
SELECT pr.nombre AS producto, sum(d.cantidad) AS unidades, sum(d.subtotal) AS ingreso,
       round(sum(d.subtotal) / sum(d.cantidad), 2) AS precio_medio
  FROM detalle_pedido d
  JOIN pedido pe USING (id_pedido)
  JOIN producto pr USING (id_producto)
 WHERE pe.estado_pedido = 'PAGADO' AND d.estado_linea <> 'ANULADO'
 GROUP BY pr.id_producto
 ORDER BY ingreso DESC
 FETCH FIRST 5 ROWS WITH TIES;

-- C11. Arqueo de caja
SELECT * FROM vw_arqueo_caja ORDER BY id_turno;

-- C12. Estado actual de las mesas
SELECT * FROM vw_estado_mesas ORDER BY numero_mesa;
