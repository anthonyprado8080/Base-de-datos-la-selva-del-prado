<?php

namespace App\Repositories\Contracts;

interface CobroRepositoryInterface
{
    public function registrarCliente(string $tipo, string $numero, string $nombre, ?string $direccion): int;

    /**
     * Emite el comprobante y registra los pagos. Devuelve el número (B001-00000006).
     *
     * @param  array<int, array{metodo: string, monto: float, recibido?: float, operacion?: string}>  $pagos
     */
    public function cobrar(int $idPedido, string $serie, array $pagos, ?int $idCliente): string;

    public function comprobantes(): array;

    public function comprobante(string $numero): ?object;

    public function anularComprobante(string $numero, string $dniAdmin, string $motivo): void;
}
