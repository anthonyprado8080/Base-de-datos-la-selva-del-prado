<?php

namespace App\Repositories\Pg;

use App\Repositories\Contracts\CajaRepositoryInterface;

class CajaRepository extends RepositorioPostgres implements CajaRepositoryInterface
{
    public function turnoAbierto(): ?object
    {
        return $this->fila('SELECT * FROM vw_arqueo_caja WHERE fecha_cierre IS NULL');
    }

    public function abrir(string $dniCajero, float $montoInicial): int
    {
        return (int) $this->fila('SELECT fn_abrir_caja(?, ?) AS id', [$dniCajero, $montoInicial])->id;
    }

    public function registrarMovimiento(string $tipo, string $concepto, float $monto): void
    {
        $this->fila('SELECT fn_movimiento_caja(?, ?, ?)', [$tipo, $concepto, $monto]);
    }

    public function movimientos(int $idTurno): array
    {
        return $this->filas('SELECT * FROM movimiento_caja WHERE id_turno = ? ORDER BY fecha', [$idTurno]);
    }

    public function cerrar(float $montoContado, ?string $observacion): float
    {
        return (float) $this->fila('SELECT fn_cerrar_caja(?, ?) AS diferencia', [$montoContado, $observacion])->diferencia;
    }

    public function metodosPago(): array
    {
        return $this->filas('SELECT * FROM metodo_pago WHERE activo ORDER BY id_metodo');
    }

    public function series(): array
    {
        return $this->filas('SELECT * FROM serie_comprobante WHERE activa ORDER BY tipo_comprobante, serie');
    }
}
