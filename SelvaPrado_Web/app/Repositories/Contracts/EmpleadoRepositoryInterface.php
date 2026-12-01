<?php

namespace App\Repositories\Contracts;

use App\Models\Usuario;

interface EmpleadoRepositoryInterface
{
    public function accesoPorDni(string $dni): ?Usuario;

    public function registrarAcceso(int $idEmpleado): void;

    /** @return array<int, object> */
    public function listar(): array;

    public function crear(array $datos): int;

    public function cambiarActivo(int $idEmpleado, bool $activo): void;

    public function guardarClave(int $idEmpleado, string $hash): void;
}
