<?php

use Illuminate\Support\Carbon;

if (! function_exists('soles')) {
    /** Formatea un importe: 1234.5 -> "S/ 1,234.50" */
    function soles($monto): string
    {
        return 'S/ ' . number_format((float) $monto, 2, '.', ',');
    }
}

if (! function_exists('fecha')) {
    /** Formatea una fecha de PostgreSQL en hora de Lima. */
    function fecha($valor, string $formato = 'd/m/Y H:i'): string
    {
        if ($valor === null || $valor === '') {
            return '—';
        }
        return Carbon::parse($valor)->timezone('America/Lima')->format($formato);
    }
}

if (! function_exists('estado_clase')) {
    /** Clase CSS para la etiqueta de un estado. */
    function estado_clase(?string $estado): string
    {
        return 'etiqueta etiqueta-' . strtolower(str_replace([' ', '_'], '-', (string) $estado));
    }
}
