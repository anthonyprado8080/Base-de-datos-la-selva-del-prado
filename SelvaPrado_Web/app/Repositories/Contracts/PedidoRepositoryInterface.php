<?php

namespace App\Repositories\Contracts;

interface PedidoRepositoryInterface
{
    /** Abre un pedido; $numeroMesa = null significa "para llevar". Devuelve el id. */
    public function abrir(?int $numeroMesa, string $dniMozo): int;

    public function agregarProducto(int $idPedido, string $producto, int $cantidad, ?string $observacion): void;

    public function anularLinea(int $idDetalle): void;

    /** Cierra la cuenta y devuelve el total a cobrar. */
    public function cerrar(int $idPedido): float;

    public function anular(int $idPedido, string $dniAutoriza, string $motivo): void;

    public function resumen(int $idPedido): ?object;

    public function lineas(int $idPedido): array;

    public function porCobrar(): array;
}
