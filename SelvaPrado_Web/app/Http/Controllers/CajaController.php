<?php

namespace App\Http\Controllers;

use App\Http\Requests\CobroRequest;
use App\Services\CajaService;
use Illuminate\Http\Request;

class CajaController extends Controller
{
    public function __construct(private CajaService $caja)
    {
    }

    public function index()
    {
        return view('caja.index', $this->caja->panel());
    }

    public function abrir(Request $request)
    {
        $datos = $request->validate(['monto_inicial' => ['required', 'numeric', 'min:0']]);
        $this->caja->abrir($request->user(), (float) $datos['monto_inicial']);

        return back()->with('ok', 'Caja abierta.');
    }

    public function movimiento(Request $request)
    {
        $datos = $request->validate([
            'tipo' => ['required', 'in:INGRESO,EGRESO'],
            'concepto' => ['required', 'string', 'max:150'],
            'monto' => ['required', 'numeric', 'gt:0'],
        ]);
        $this->caja->movimiento($datos['tipo'], $datos['concepto'], (float) $datos['monto']);

        return back()->with('ok', 'Movimiento registrado.');
    }

    public function cerrar(Request $request)
    {
        $datos = $request->validate([
            'monto_contado' => ['required', 'numeric', 'min:0'],
            'observacion' => ['nullable', 'string', 'max:200'],
        ]);
        $diferencia = $this->caja->cerrar((float) $datos['monto_contado'], $datos['observacion'] ?? null);

        $texto = match (true) {
            abs($diferencia) < 0.005 => 'La caja cuadró exactamente.',
            $diferencia > 0 => 'Sobran ' . soles($diferencia) . '.',
            default => 'Faltan ' . soles(-$diferencia) . '.',
        };

        return back()->with('ok', "Caja cerrada. {$texto}");
    }

    public function cobro(int $pedido)
    {
        $datos = $this->caja->datosCobro($pedido);
        abort_unless($datos, 404, "No existe el pedido {$pedido}.");

        return view('caja.cobrar', $datos);
    }

    public function cobrar(CobroRequest $request, int $pedido)
    {
        $numero = $this->caja->cobrar($pedido, $request->validated());

        return redirect()->route('comprobantes.show', $numero)->with('ok', "Comprobante {$numero} emitido.");
    }
}
