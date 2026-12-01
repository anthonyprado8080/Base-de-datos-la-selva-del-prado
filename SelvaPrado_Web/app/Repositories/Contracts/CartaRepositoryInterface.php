<?php

namespace App\Repositories\Contracts;

interface CartaRepositoryInterface
{
    public function disponibles(): array;

    public function productos(): array;

    public function categorias(): array;

    public function producto(int $idProducto): ?object;

    public function crearProducto(array $datos): void;

    public function actualizarProducto(int $idProducto, float $precio, bool $disponible): void;
}
