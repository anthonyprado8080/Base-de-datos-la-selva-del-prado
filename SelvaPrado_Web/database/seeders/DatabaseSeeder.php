<?php

namespace Database\Seeders;

use App\Services\AdministracionService;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

/**
 * Da acceso web a los empleados de PRUEBA que carga 03_datos.sql.
 * Las tablas y los datos los crean los scripts SQL de SelvaPrado_BD (no hay migraciones).
 *
 *   php artisan db:seed
 *
 * Contraseña de prueba para todos: ver CLAVE_PRUEBA. Cámbiala desde «Personal»
 * antes de usar el sistema con personas reales. NO ejecutar en producción.
 */
class DatabaseSeeder extends Seeder
{
    private const CLAVE_PRUEBA = 'selva2026';

    /** DNI de los empleados ficticios de 03_datos.sql. */
    private const DNI_PRUEBA = [
        '40000001', // Anthony Administrador (ADMIN)
        '40000002', // Cajera de prueba (CAJERO)
        '40000003', // Cocinero de prueba (COCINA)
        '45873211', // Luis Tuanama (MOZO)
        '47120938', // Rosa Pinedo (MOZO)
        '70945126', // Jhon Saavedra (MOZO)
    ];

    public function run(AdministracionService $admin): void
    {
        if (app()->environment('production')) {
            $this->command->error('Este sembrador es solo para pruebas.');

            return;
        }

        $ids = DB::table('empleado')->whereIn('dni', self::DNI_PRUEBA)->pluck('id_empleado', 'dni');
        foreach ($ids as $dni => $id) {
            $admin->cambiarClave($id, self::CLAVE_PRUEBA);
            $this->command->info("Acceso web de prueba listo para el DNI {$dni}");
        }
    }
}
