<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Foundation\Auth\User as Authenticatable;

/**
 * Acceso web de un empleado (tabla acceso_web).
 * La contraseña se guarda solo como hash bcrypt en clave_hash.
 */
class Usuario extends Authenticatable
{
    protected $table = 'acceso_web';
    protected $primaryKey = 'id_empleado';
    public $incrementing = false;
    public $timestamps = false;

    protected $fillable = ['id_empleado', 'clave_hash'];
    protected $hidden = ['clave_hash', 'recordar_token'];
    protected $with = ['empleado'];

    public function empleado(): BelongsTo
    {
        return $this->belongsTo(Empleado::class, 'id_empleado', 'id_empleado');
    }

    public function getAuthPasswordName(): string
    {
        return 'clave_hash';
    }

    public function getRememberTokenName(): string
    {
        return 'recordar_token';
    }

    public function dni(): string
    {
        return $this->empleado->dni;
    }

    public function rol(): string
    {
        return $this->empleado->rol;
    }

    public function nombre(): string
    {
        return $this->empleado->nombres . ' ' . $this->empleado->apellidos;
    }

    public function tieneRol(string ...$roles): bool
    {
        return in_array($this->rol(), $roles, true);
    }
}
