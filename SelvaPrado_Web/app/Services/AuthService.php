<?php

namespace App\Services;

use App\Exceptions\ReglaNegocioException;
use App\Repositories\Contracts\EmpleadoRepositoryInterface;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;

class AuthService
{
    public function __construct(private EmpleadoRepositoryInterface $empleados)
    {
    }

    /** Inicia sesión con DNI y contraseña. */
    public function ingresar(string $dni, string $clave, bool $recordar): void
    {
        $usuario = $this->empleados->accesoPorDni($dni);

        // Mismo mensaje si no existe o si la clave es incorrecta: no revela qué DNI existen.
        if (! $usuario || ! Hash::check($clave, $usuario->clave_hash)) {
            throw new ReglaNegocioException('DNI o contraseña incorrectos.');
        }
        if (! $usuario->empleado->activo) {
            throw new ReglaNegocioException('Tu usuario está desactivado. Habla con el administrador.');
        }

        Auth::login($usuario, $recordar);
        $this->empleados->registrarAcceso($usuario->id_empleado);
    }

    public function salir(): void
    {
        Auth::logout();
    }

    /** Pantalla inicial según el puesto. */
    public function rutaInicial(string $rol): string
    {
        return match ($rol) {
            'COCINA' => 'cocina.index',
            'CAJERO' => 'caja.index',
            'ADMIN' => 'reportes.index',
            default => 'mesas.index',
        };
    }
}
