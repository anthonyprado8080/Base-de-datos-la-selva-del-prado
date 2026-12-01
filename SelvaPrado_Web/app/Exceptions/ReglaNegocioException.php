<?php

namespace App\Exceptions;

use RuntimeException;

/**
 * Una regla del negocio rechazó la operación.
 * Casi siempre la lanza PostgreSQL (triggers, funciones o restricciones)
 * y el repositorio la convierte en un mensaje legible para el usuario.
 */
class ReglaNegocioException extends RuntimeException
{
}
