<?php

namespace App\Repositories\Contracts;

interface CocinaRepositoryInterface
{
    /** Líneas pendientes de preparar (vista vw_comanda). */
    public function comanda(): array;

    public function cambiarEstado(int $idDetalle, string $estado): void;
}
