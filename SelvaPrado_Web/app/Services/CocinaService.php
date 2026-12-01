<?php

namespace App\Services;

use App\Repositories\Contracts\CocinaRepositoryInterface;

/** Comanda de cocina y bar. */
class CocinaService
{
    /** Orden en que avanza una línea; el último paso lo marca el mozo al servir. */
    public const SIGUIENTE = [
        'PENDIENTE' => 'EN_PREPARACION',
        'EN_PREPARACION' => 'LISTO',
        'LISTO' => 'ENTREGADO',
    ];

    public function __construct(private CocinaRepositoryInterface $cocina)
    {
    }

    /** @return array<string, array<int, object>> Líneas agrupadas por área (COCINA, BAR). */
    public function comandaPorArea(): array
    {
        $areas = ['COCINA' => [], 'BAR' => []];
        foreach ($this->cocina->comanda() as $linea) {
            $areas[$linea->area_preparacion][] = $linea;
        }

        return $areas;
    }

    public function cambiarEstado(int $idDetalle, string $estado): void
    {
        $this->cocina->cambiarEstado($idDetalle, $estado);
    }
}
