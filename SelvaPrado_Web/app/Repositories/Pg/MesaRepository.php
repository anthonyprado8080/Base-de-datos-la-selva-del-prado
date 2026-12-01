<?php

namespace App\Repositories\Pg;

use App\Repositories\Contracts\MesaRepositoryInterface;

class MesaRepository extends RepositorioPostgres implements MesaRepositoryInterface
{
    public function estados(): array
    {
        return $this->filas(
            'SELECT m.numero_mesa, m.capacidad, m.estado, m.id_pedido, t.total, t.mozo
               FROM vw_estado_mesas m
               LEFT JOIN vw_total_pedido t ON t.id_pedido = m.id_pedido
              ORDER BY m.numero_mesa');
    }

    public function pedidosParaLlevar(): array
    {
        return $this->filas(
            "SELECT * FROM vw_total_pedido
              WHERE tipo_pedido = 'LLEVAR' AND estado_pedido IN ('ABIERTO', 'CERRADO')
              ORDER BY id_pedido");
    }
}
