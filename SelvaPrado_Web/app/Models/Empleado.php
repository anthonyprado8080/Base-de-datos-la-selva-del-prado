<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

/** Ficha del empleado (tabla empleado). Solo lectura desde la aplicación, salvo por el repositorio. */
class Empleado extends Model
{
    protected $table = 'empleado';
    protected $primaryKey = 'id_empleado';
    public $timestamps = false;

    protected $casts = ['activo' => 'boolean'];
}
