<?php

namespace App\Services;

use App\Exceptions\ReglaNegocioException;
use App\Models\Usuario;
use App\Repositories\Contracts\CartaRepositoryInterface;
use App\Repositories\Contracts\MesaRepositoryInterface;
use App\Repositories\Contracts\PedidoRepositoryInterface;

/** Atención en salón: mesas, pedidos y sus líneas. */
class PedidoService
{
    public function __construct(
        private PedidoRepositoryInterface $pedidos,
        private MesaRepositoryInterface $mesas,
        private CartaRepositoryInterface $carta,
    ) {
    }

    public function tablero(): array
    {
        return [
            'mesas' => $this->mesas->estados(),
            'paraLlevar' => $this->mesas->pedidosParaLlevar(),
        ];
    }

    /** Abre un pedido a nombre del empleado que inició sesión. */
    public function abrir(?int $numeroMesa, Usuario $mozo): int
    {
        return $this->pedidos->abrir($numeroMesa, $mozo->dni());
    }

    /** Datos de la pantalla del pedido (cabecera, líneas y carta), o null si no existe. */
    public function detalle(int $idPedido): ?array
    {
        $pedido = $this->pedidos->resumen($idPedido);
        if (! $pedido) {
            return null;
        }

        $carta = [];
        foreach ($this->carta->disponibles() as $producto) {
            $carta[$producto->categoria][] = $producto;
        }

        return [
            'pedido' => $pedido,
            'lineas' => $this->pedidos->lineas($idPedido),
            'carta' => $carta,
        ];
    }

    public function agregar(int $idPedido, int $idProducto, int $cantidad, ?string $observacion): void
    {
        $producto = $this->carta->producto($idProducto);
        if (! $producto) {
            throw new ReglaNegocioException('El producto no existe.');
        }
        $this->pedidos->agregarProducto($idPedido, $producto->nombre, $cantidad, $observacion ?: null);
    }

    public function anularLinea(int $idDetalle): void
    {
        $this->pedidos->anularLinea($idDetalle);
    }

    public function cerrar(int $idPedido): float
    {
        return $this->pedidos->cerrar($idPedido);
    }

    public function anular(int $idPedido, Usuario $autoriza, string $motivo): void
    {
        $this->pedidos->anular($idPedido, $autoriza->dni(), $motivo);
    }
}
