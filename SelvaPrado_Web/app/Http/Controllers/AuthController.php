<?php

namespace App\Http\Controllers;

use App\Http\Requests\LoginRequest;
use App\Services\AuthService;
use Illuminate\Http\Request;

class AuthController extends Controller
{
    public function __construct(private AuthService $auth)
    {
    }

    public function formulario()
    {
        return view('auth.login');
    }

    public function ingresar(LoginRequest $request)
    {
        $this->auth->ingresar($request->dni, $request->clave, $request->boolean('recordar'));
        $request->session()->regenerate();

        return redirect()->route($this->auth->rutaInicial($request->user()->rol()));
    }

    public function salir(Request $request)
    {
        $this->auth->salir();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('login');
    }

    public function inicio(Request $request)
    {
        return redirect()->route($this->auth->rutaInicial($request->user()->rol()));
    }
}
