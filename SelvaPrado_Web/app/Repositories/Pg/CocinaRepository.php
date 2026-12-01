<?php

namespace App\Repositories\Pg;

use App\Repositories\Contracts\CocinaRepositoryInterface;

class CocinaRepository extends RepositorioPostgres implements CocinaRepositoryInterface
{
    public function comanda(): array
    {
        return $this->filas('SELECT * FROM vw_comanda');
    }

    public function cambiarEstado(int $idDetalle, string $estado): void
    {
        // El trigger trg_detalle impide que el estado retroceda.
        $this->fila('SELECT fn_estado_linea(?, ?)', [$idDetalle, $estado]);
    }
}
