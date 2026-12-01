<?php

namespace App\Http\Controllers;

use App\Services\CajaService;
use Illuminate\Http\Request;

class ComprobanteController extends Controller
{
    public function __construct(private CajaService $caja)
    {
    }

    public function index()
    {
        return view('comprobantes.index', ['comprobantes' => $this->caja->comprobantes()]);
    }

    public function show(string $numero)
    {
        $comprobante = $this->caja->comprobante($numero);
        abort_unless($comprobante, 404, 'No existe ese comprobante.');

        return view('comprobantes.show', ['c' => $comprobante]);
    }

    public function anular(Request $request, string $numero)
    {
        $datos = $request->validate(['motivo' => ['required', 'string', 'max:150']],
            ['motivo.required' => 'Escribe el motivo de la anulación.']);
        $this->caja->anularComprobante($numero, $request->user(), $datos['motivo']);

        return back()->with('ok', "Comprobante {$numero} anulado. El pedido vuelve a estar por cobrar.");
    }
}
