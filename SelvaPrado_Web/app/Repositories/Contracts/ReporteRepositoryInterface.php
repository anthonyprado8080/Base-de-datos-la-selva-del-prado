<?php

namespace App\Repositories\Contracts;

interface ReporteRepositoryInterface
{
    /** Venta total, comprobantes y ticket promedio de los comprobantes vigentes. */
    public function resumen(): object;

    public function cajaDiaria(): array;

    public function arqueos(): array;

    public function ventasPorMozo(): array;

    public function topProductos(int $cantidad): array;
}
