<?php

namespace App\Repositories\Pg;

use App\Repositories\Contracts\ReporteRepositoryInterface;

class ReporteRepository extends RepositorioPostgres implements ReporteRepositoryInterface
{
    public function resumen(): object
    {
        return $this->fila(
            "SELECT coalesce(sum(total_pagar), 0) AS venta_total,
                    count(*) AS comprobantes,
                    coalesce(round(avg(total_pagar), 2), 0) AS ticket_promedio,
                    coalesce(sum(igv), 0) AS igv_total
               FROM comprobante WHERE estado = 'EMITIDO'");
    }

    public function cajaDiaria(): array
    {
        return $this->filas('SELECT * FROM vw_caja_diaria ORDER BY fecha DESC, metodo_pago');
    }

    public function arqueos(): array
    {
        return $this->filas('SELECT * FROM vw_arqueo_caja ORDER BY id_turno DESC');
    }

    public function ventasPorMozo(): array
    {
        return $this->filas(
            "SELECT e.nombres || ' ' || e.apellidos AS mozo, count(*) AS pedidos_cobrados,
                    sum(co.total_pagar) AS venta, round(avg(co.total_pagar), 2) AS ticket_promedio
               FROM comprobante co
               JOIN pedido pe USING (id_pedido)
               JOIN empleado e ON e.id_empleado = pe.id_mozo
              WHERE co.estado = 'EMITIDO'
              GROUP BY e.id_empleado
              ORDER BY venta DESC");
    }

    public function topProductos(int $cantidad): array
    {
        return $this->filas(
            "SELECT pr.nombre AS producto, sum(d.cantidad) AS unidades, sum(d.subtotal) AS ingreso
               FROM detalle_pedido d
               JOIN pedido pe USING (id_pedido)
               JOIN producto pr USING (id_producto)
              WHERE pe.estado_pedido = 'PAGADO' AND d.estado_linea <> 'ANULADO'
              GROUP BY pr.id_producto
              ORDER BY ingreso DESC
              FETCH FIRST ? ROWS WITH TIES", [$cantidad]);
    }
}
