<?php

namespace App\Services;

use App\Repositories\Contracts\ReporteRepositoryInterface;

class ReporteService
{
    public function __construct(private ReporteRepositoryInterface $reportes)
    {
    }

    public function tablero(): array
    {
        return [
            'resumen' => $this->reportes->resumen(),
            'cajaDiaria' => $this->reportes->cajaDiaria(),
            'arqueos' => $this->reportes->arqueos(),
            'mozos' => $this->reportes->ventasPorMozo(),
            'productos' => $this->reportes->topProductos(5),
        ];
    }
}
