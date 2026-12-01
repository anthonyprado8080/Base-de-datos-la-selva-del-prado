<?php

namespace App\Repositories\Contracts;

interface CajaRepositoryInterface
{
    /** Turno abierto con su arqueo en curso (vista vw_arqueo_caja), o null. */
    public function turnoAbierto(): ?object;

    public function abrir(string $dniCajero, float $montoInicial): int;

    public function registrarMovimiento(string $tipo, string $concepto, float $monto): void;

    public function movimientos(int $idTurno): array;

    /** Cierra la caja y devuelve la diferencia (contado - esperado). */
    public function cerrar(float $montoContado, ?string $observacion): float;

    public function metodosPago(): array;

    public function series(): array;
}
