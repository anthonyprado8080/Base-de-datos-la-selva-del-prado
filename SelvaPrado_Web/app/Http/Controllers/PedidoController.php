<?php

namespace App\Http\Controllers;

use App\Services\PedidoService;
use Illuminate\Http\Request;

class PedidoController extends Controller
{
    public function __construct(private PedidoService $pedidos)
    {
    }

    /** Tablero de mesas. */
    public function mesas()
    {
        return view('mesas.index', $this->pedidos->tablero());
    }

    public function abrir(Request $request)
    {
        $datos = $request->validate(['mesa' => ['nullable', 'integer', 'min:1']]);
        $id = $this->pedidos->abrir($datos['mesa'] ?? null, $request->user());

        return redirect()->route('pedidos.show', $id)->with('ok', "Pedido {$id} abierto.");
    }

    public function show(int $pedido)
    {
        $datos = $this->pedidos->detalle($pedido);
        abort_unless($datos, 404, "No existe el pedido {$pedido}.");

        return view('pedidos.show', $datos);
    }

    public function agregar(Request $request, int $pedido)
    {
        $datos = $request->validate([
            'id_producto' => ['required', 'integer'],
            'cantidad' => ['required', 'integer', 'min:1', 'max:99'],
            'observacion' => ['nullable', 'string', 'max:150'],
        ], ['id_producto.required' => 'Elige un producto.']);

        $this->pedidos->agregar($pedido, (int) $datos['id_producto'], (int) $datos['cantidad'], $datos['observacion'] ?? null);

        return back()->with('ok', 'Producto agregado.');
    }

    public function anularLinea(int $pedido, int $linea)
    {
        $this->pedidos->anularLinea($linea);

        return back()->with('ok', 'Línea anulada.');
    }

    public function cerrar(int $pedido)
    {
        $total = $this->pedidos->cerrar($pedido);

        return redirect()->route('mesas.index')->with('ok', "Cuenta del pedido {$pedido} cerrada: " . soles($total) . '.');
    }

    public function anular(Request $request, int $pedido)
    {
        $datos = $request->validate(['motivo' => ['required', 'string', 'max:150']],
            ['motivo.required' => 'Escribe el motivo de la anulación.']);
        $this->pedidos->anular($pedido, $request->user(), $datos['motivo']);

        return redirect()->route('mesas.index')->with('ok', "Pedido {$pedido} anulado.");
    }
}
