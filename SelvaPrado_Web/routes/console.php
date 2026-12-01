<?php

use App\Services\AdministracionService;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;

/*
 * Asigna la contraseña web de un empleado desde la consola. Sirve para dar acceso al
 * primer administrador en producción (donde no se usa el sembrador de prueba):
 *
 *   php artisan selva:clave 40000001
 *
 * La contraseña se pide oculta y solo se guarda su hash bcrypt.
 */
Artisan::command('selva:clave {dni : DNI del empleado}', function (AdministracionService $admin) {
    $empleado = DB::table('empleado')->where('dni', $this->argument('dni'))->first();
    if (! $empleado) {
        $this->error('No existe un empleado con ese DNI.');

        return 1;
    }

    $clave = $this->secret("Nueva contraseña para {$empleado->nombres} {$empleado->apellidos} ({$empleado->rol})");
    if (strlen((string) $clave) < 8) {
        $this->error('La contraseña debe tener al menos 8 caracteres.');

        return 1;
    }
    if ($this->secret('Repite la contraseña') !== $clave) {
        $this->error('Las contraseñas no coinciden.');

        return 1;
    }

    $admin->cambiarClave($empleado->id_empleado, $clave);
    $this->info('Contraseña guardada.');

    return 0;
})->purpose('Asigna la contraseña web de un empleado');
