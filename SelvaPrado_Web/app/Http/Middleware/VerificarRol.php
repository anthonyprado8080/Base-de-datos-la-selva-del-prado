<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

/**
 * Deja pasar solo a los puestos indicados en la ruta: ->middleware('rol:MOZO,ADMIN').
 * Si el empleado fue desactivado, cierra su sesión.
 */
class VerificarRol
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $usuario = $request->user();

        if (! $usuario->empleado->activo) {
            Auth::logout();
            $request->session()->invalidate();

            return redirect()->route('login')->with('error', 'Tu usuario fue desactivado.');
        }

        abort_unless($usuario->tieneRol(...$roles), 403, 'Tu puesto no tiene acceso a esta pantalla.');

        return $next($request);
    }
}
