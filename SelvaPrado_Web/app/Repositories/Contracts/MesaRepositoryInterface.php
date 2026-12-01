<?php

namespace App\Repositories\Contracts;

interface MesaRepositoryInterface
{
    /** Estado de cada mesa (vista vw_estado_mesas). */
    public function estados(): array;

    /** Pedidos para llevar que aún no se cobran. */
    public function pedidosParaLlevar(): array;
}
