<?php

namespace App\Repositories\Pg;

use App\Models\Usuario;
use App\Repositories\Contracts\EmpleadoRepositoryInterface;

class EmpleadoRepository extends RepositorioPostgres implements EmpleadoRepositoryInterface
{
    public function accesoPorDni(string $dni): ?Usuario
    {
        return $this->ejecutar(fn () => Usuario::query()
            ->whereHas('empleado', fn ($q) => $q->where('dni', $dni))
            ->first());
    }

    public function registrarAcceso(int $idEmpleado): void
    {
        $this->sentencia('UPDATE acceso_web SET ultimo_acceso = now() WHERE id_empleado = ?', [$idEmpleado]);
    }

    public function listar(): array
    {
        return $this->filas(
            "SELECT e.id_empleado, e.dni, e.nombres, e.apellidos, e.telefono, e.rol, e.activo,
                    a.id_empleado IS NOT NULL AS tiene_acceso, a.ultimo_acceso
               FROM empleado e
               LEFT JOIN acceso_web a USING (id_empleado)
              ORDER BY e.activo DESC,
                       array_position(ARRAY['ADMIN','CAJERO','MOZO','COCINA'], e.rol::TEXT),
                       e.apellidos");
    }

    public function crear(array $datos): int
    {
        return (int) $this->fila(
            'INSERT INTO empleado (dni, nombres, apellidos, telefono, rol)
             VALUES (?, ?, ?, ?, ?) RETURNING id_empleado',
            [$datos['dni'], $datos['nombres'], $datos['apellidos'], $datos['telefono'] ?: null, $datos['rol']]
        )->id_empleado;
    }

    public function cambiarActivo(int $idEmpleado, bool $activo): void
    {
        $this->sentencia('UPDATE empleado SET activo = ? WHERE id_empleado = ?', [$activo, $idEmpleado]);
    }

    public function guardarClave(int $idEmpleado, string $hash): void
    {
        $this->sentencia(
            'INSERT INTO acceso_web (id_empleado, clave_hash) VALUES (?, ?)
             ON CONFLICT (id_empleado) DO UPDATE
                SET clave_hash = EXCLUDED.clave_hash, recordar_token = NULL',
            [$idEmpleado, $hash]
        );
    }
}
