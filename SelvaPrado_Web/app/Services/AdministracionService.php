<?php

namespace App\Services;

use App\Repositories\Contracts\CartaRepositoryInterface;
use App\Repositories\Contracts\EmpleadoRepositoryInterface;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

/** Mantenimiento de la carta y del personal (solo administrador). */
class AdministracionService
{
    public function __construct(
        private CartaRepositoryInterface $carta,
        private EmpleadoRepositoryInterface $empleados,
    ) {
    }

    public function productos(): array
    {
        return ['productos' => $this->carta->productos(), 'categorias' => $this->carta->categorias()];
    }

    public function crearProducto(array $datos): void
    {
        $this->carta->crearProducto($datos);
    }

    public function actualizarProducto(int $idProducto, float $precio, bool $disponible): void
    {
        $this->carta->actualizarProducto($idProducto, $precio, $disponible);
    }

    public function empleados(): array
    {
        return $this->empleados->listar();
    }

    public function crearEmpleado(array $datos, ?string $clave): void
    {
        // Ficha y acceso se guardan juntos o no se guarda nada.
        DB::transaction(function () use ($datos, $clave) {
            $id = $this->empleados->crear($datos);
            if ($clave) {
                $this->empleados->guardarClave($id, Hash::make($clave));
            }
        });
    }

    public function cambiarActivo(int $idEmpleado, bool $activo): void
    {
        $this->empleados->cambiarActivo($idEmpleado, $activo);
    }

    /** Solo se guarda el hash bcrypt; la contraseña nunca llega a la base. */
    public function cambiarClave(int $idEmpleado, string $clave): void
    {
        $this->empleados->guardarClave($idEmpleado, Hash::make($clave));
    }
}
