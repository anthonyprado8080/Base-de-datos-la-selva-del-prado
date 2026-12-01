<?php

namespace App\Repositories\Pg;

use App\Repositories\Contracts\CobroRepositoryInterface;

class CobroRepository extends RepositorioPostgres implements CobroRepositoryInterface
{
    public function registrarCliente(string $tipo, string $numero, string $nombre, ?string $direccion): int
    {
        return (int) $this->fila('SELECT fn_registrar_cliente(?, ?, ?, ?) AS id',
            [$tipo, $numero, $nombre, $direccion])->id;
    }

    public function cobrar(int $idPedido, string $serie, array $pagos, ?int $idCliente): string
    {
        // fn_cobrar emite el comprobante, registra los pagos y marca el pedido como PAGADO
        // en una sola transacción: o se hace todo o nada.
        return $this->fila('SELECT fn_cobrar(?, ?, ?::jsonb, ?) AS numero',
            [$idPedido, $serie, json_encode(array_values($pagos)), $idCliente])->numero;
    }

    public function comprobantes(): array
    {
        return $this->filas('SELECT * FROM vw_comprobante_detallado ORDER BY fecha_emision DESC LIMIT 200');
    }

    public function comprobante(string $numero): ?object
    {
        return $this->fila('SELECT * FROM vw_comprobante_detallado WHERE numero_comprobante = ?', [$numero]);
    }

    public function anularComprobante(string $numero, string $dniAdmin, string $motivo): void
    {
        $this->fila('SELECT fn_anular_comprobante(?, ?, ?)', [$numero, $dniAdmin, $motivo]);
    }
}
