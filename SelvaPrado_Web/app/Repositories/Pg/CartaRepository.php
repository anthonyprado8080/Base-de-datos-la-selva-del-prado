<?php

namespace App\Repositories\Pg;

use App\Repositories\Contracts\CartaRepositoryInterface;

class CartaRepository extends RepositorioPostgres implements CartaRepositoryInterface
{
    public function disponibles(): array
    {
        return $this->filas('SELECT * FROM vw_carta_disponible ORDER BY categoria DESC, producto');
    }

    public function productos(): array
    {
        return $this->filas(
            'SELECT p.id_producto, p.nombre, p.descripcion, p.precio, p.disponible,
                    p.id_categoria, c.nombre_categoria
               FROM producto p JOIN categoria c USING (id_categoria)
              ORDER BY c.nombre_categoria DESC, p.nombre');
    }

    public function categorias(): array
    {
        return $this->filas('SELECT * FROM categoria ORDER BY nombre_categoria DESC');
    }

    public function producto(int $idProducto): ?object
    {
        return $this->fila('SELECT * FROM producto WHERE id_producto = ?', [$idProducto]);
    }

    public function crearProducto(array $datos): void
    {
        $this->sentencia(
            'INSERT INTO producto (id_categoria, nombre, descripcion, precio) VALUES (?, ?, ?, ?)',
            [$datos['id_categoria'], $datos['nombre'], $datos['descripcion'] ?: null, $datos['precio']]
        );
    }

    public function actualizarProducto(int $idProducto, float $precio, bool $disponible): void
    {
        // Si cambia el precio, el trigger trg_producto_precio lo anota en historial_precio.
        $this->sentencia(
            'UPDATE producto SET precio = ?, disponible = ? WHERE id_producto = ?',
            [$precio, $disponible, $idProducto]
        );
    }
}
