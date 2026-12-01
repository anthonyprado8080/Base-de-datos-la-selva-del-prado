<?php

namespace App\Http\Controllers;

use App\Services\CocinaService;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class CocinaController extends Controller
{
    public function __construct(private CocinaService $cocina)
    {
    }

    public function index()
    {
        return view('cocina.index', [
            'areas' => $this->cocina->comandaPorArea(),
            'siguiente' => CocinaService::SIGUIENTE,
        ]);
    }

    public function avanzar(Request $request, int $linea)
    {
        $datos = $request->validate(['estado' => ['required', Rule::in(array_values(CocinaService::SIGUIENTE))]]);
        $this->cocina->cambiarEstado($linea, $datos['estado']);

        return back();
    }
}
