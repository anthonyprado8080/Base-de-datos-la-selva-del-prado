<?php

namespace App\Repositories\Pg;

use App\Repositories\Contracts\PedidoRepositoryInterface;

/**
 * Pedidos. Toda escritura pasa por las funciones de la base de datos
 * (fn_abrir_pedido, fn_agregar_producto, ...), que hacen cumplir las reglas.
 */
class PedidoRepository extends RepositorioPostgres implements PedidoRepositoryInterface
{
    public function abrir(?int $numeroMesa, string $dniMozo): int
    {
        return (int) $this->fila('SELECT fn_abrir_pedido(?, ?) AS id', [$numeroMesa, $dniMozo])->id;
    }

    public function agregarProducto(int $idPedido, string $producto, int $cantidad, ?string $observacion): void
    {
        $this->fila('SELECT fn_agregar_producto(?, ?, ?, ?)', [$idPedido, $producto, $cantidad, $observacion]);
    }

    public function anularLinea(int $idDetalle): void
    {
        $this->fila("SELECT fn_estado_linea(?, 'ANULADO')", [$idDetalle]);
    }

    public function cerrar(int $idPedido): float
    {
        return (float) $this->fila('SELECT fn_cerrar_pedido(?) AS total', [$idPedido])->total;
    }

    public function anular(int $idPedido, string $dniAutoriza, string $motivo): void
    {
        $this->fila('SELECT fn_anular_pedido(?, ?, ?)', [$idPedido, $dniAutoriza, $motivo]);
    }

    public function resumen(int $idPedido): ?object
    {
        return $this->fila(
            'SELECT t.*, p.fecha_hora_apertura, p.fecha_hora_cierre, p.motivo_anulacion
               FROM vw_total_pedido t JOIN pedido p USING (id_pedido)
              WHERE t.id_pedido = ?', [$idPedido]);
    }

    public function lineas(int $idPedido): array
    {
        return $this->filas(
            'SELECT id_detalle, categoria, area_preparacion, producto, cantidad, precio_unitario,
                    subtotal, estado_linea, hora_registro, observacion
               FROM vw_detalle_pedido
              WHERE id_pedido = ?
              ORDER BY id_detalle', [$idPedido]);
    }

    public function porCobrar(): array
    {
        return $this->filas("SELECT * FROM vw_total_pedido WHERE estado_pedido = 'CERRADO' ORDER BY id_pedido");
    }
}
