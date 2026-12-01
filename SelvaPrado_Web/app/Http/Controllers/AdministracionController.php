<?php

namespace App\Http\Controllers;

use App\Services\AdministracionService;
use Illuminate\Http\Request;

class AdministracionController extends Controller
{
    public function __construct(private AdministracionService $admin)
    {
    }

    // ---------- Carta ----------
    public function productos()
    {
        return view('admin.productos', $this->admin->productos());
    }

    public function crearProducto(Request $request)
    {
        $datos = $request->validate([
            'id_categoria' => ['required', 'integer'],
            'nombre' => ['required', 'string', 'max:80'],
            'descripcion' => ['nullable', 'string', 'max:200'],
            'precio' => ['required', 'numeric', 'gt:0'],
        ]);
        $this->admin->crearProducto($datos);

        return back()->with('ok', "Producto «{$datos['nombre']}» agregado a la carta.");
    }

    public function actualizarProducto(Request $request, int $producto)
    {
        $datos = $request->validate(['precio' => ['required', 'numeric', 'gt:0']]);
        $this->admin->actualizarProducto($producto, (float) $datos['precio'], $request->boolean('disponible'));

        return back()->with('ok', 'Producto actualizado.');
    }

    // ---------- Personal ----------
    public function empleados()
    {
        return view('admin.empleados', ['empleados' => $this->admin->empleados()]);
    }

    public function crearEmpleado(Request $request)
    {
        $datos = $request->validate([
            'dni' => ['required', 'digits:8'],
            'nombres' => ['required', 'string', 'max:60'],
            'apellidos' => ['required', 'string', 'max:60'],
            'telefono' => ['nullable', 'regex:/^9\d{8}$/'],
            'rol' => ['required', 'in:ADMIN,CAJERO,MOZO,COCINA'],
            'clave' => ['nullable', 'string', 'min:8'],
        ], ['telefono.regex' => 'El teléfono debe tener 9 dígitos y empezar en 9.']);
        $this->admin->crearEmpleado($datos, $datos['clave'] ?? null);

        return back()->with('ok', "Empleado {$datos['nombres']} registrado.");
    }

    public function cambiarActivo(Request $request, int $empleado)
    {
        abort_if($empleado === $request->user()->id_empleado, 422, 'No puedes desactivarte a ti mismo.');
        $this->admin->cambiarActivo($empleado, $request->boolean('activo'));

        return back()->with('ok', 'Estado del empleado actualizado.');
    }

    public function cambiarClave(Request $request, int $empleado)
    {
        $datos = $request->validate(['clave' => ['required', 'string', 'min:8']],
            ['clave.min' => 'La contraseña debe tener al menos 8 caracteres.']);
        $this->admin->cambiarClave($empleado, $datos['clave']);

        return back()->with('ok', 'Contraseña de acceso actualizada.');
    }
}
