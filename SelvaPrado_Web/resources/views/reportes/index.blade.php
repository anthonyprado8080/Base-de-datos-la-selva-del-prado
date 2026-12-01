@extends('layouts.app')
@section('titulo', 'Reportes')

@section('contenido')
<h1>Reportes</h1>
<p class="sub">Solo se cuentan los comprobantes vigentes (no anulados).</p>

<div class="rejilla rejilla-3" style="margin-bottom: 1rem">
    <div class="kpi"><div class="nombre">Venta total</div><div class="valor">{{ soles($resumen->venta_total) }}</div></div>
    <div class="kpi"><div class="nombre">Comprobantes</div><div class="valor">{{ $resumen->comprobantes }}</div></div>
    <div class="kpi"><div class="nombre">Ticket promedio</div><div class="valor">{{ soles($resumen->ticket_promedio) }}</div></div>
    <div class="kpi"><div class="nombre">IGV incluido</div><div class="valor">{{ soles($resumen->igv_total) }}</div></div>
</div>

<div class="rejilla rejilla-2">
    <section class="tarjeta">
        <h2>Caja diaria por método de pago</h2>
        <div class="tabla-envoltura">
            <table>
                <thead><tr><th>Fecha</th><th>Método</th><th class="num">Comprobantes</th><th class="num">Cobrado</th></tr></thead>
                <tbody>
                @forelse($cajaDiaria as $d)
                    <tr><td>{{ fecha($d->fecha, 'd/m/Y') }}</td><td>{{ $d->metodo_pago }}</td>
                        <td class="num">{{ $d->comprobantes }}</td><td class="num">{{ soles($d->total_cobrado) }}</td></tr>
                @empty
                    <tr><td colspan="4" class="vacio">Sin cobros.</td></tr>
                @endforelse
                </tbody>
            </table>
        </div>
    </section>

    <section class="tarjeta">
        <h2>Arqueos de caja</h2>
        <div class="tabla-envoltura">
            <table>
                <thead><tr><th>Turno</th><th>Apertura</th><th class="num">Esperado</th><th class="num">Contado</th><th class="num">Diferencia</th></tr></thead>
                <tbody>
                @foreach($arqueos as $a)
                    <tr>
                        <td>{{ $a->id_turno }} <div class="sub" style="margin: 0; font-size: .78rem">{{ $a->cajero }}</div></td>
                        <td>{{ fecha($a->fecha_apertura, 'd/m H:i') }}</td>
                        <td class="num">{{ soles($a->efectivo_esperado) }}</td>
                        <td class="num">{{ $a->monto_contado !== null ? soles($a->monto_contado) : 'Abierta' }}</td>
                        <td class="num">{{ $a->diferencia !== null ? soles($a->diferencia) : '—' }}</td>
                    </tr>
                @endforeach
                </tbody>
            </table>
        </div>
    </section>

    <section class="tarjeta">
        <h2>Ventas por mozo</h2>
        <div class="tabla-envoltura">
            <table>
                <thead><tr><th>Mozo</th><th class="num">Cobrados</th><th class="num">Venta</th><th class="num">Ticket</th></tr></thead>
                <tbody>
                @foreach($mozos as $m)
                    <tr><td>{{ $m->mozo }}</td><td class="num">{{ $m->pedidos_cobrados }}</td>
                        <td class="num">{{ soles($m->venta) }}</td><td class="num">{{ soles($m->ticket_promedio) }}</td></tr>
                @endforeach
                </tbody>
            </table>
        </div>
    </section>

    <section class="tarjeta">
        <h2>Productos con más ingreso</h2>
        <div class="tabla-envoltura">
            <table>
                <thead><tr><th>Producto</th><th class="num">Unidades</th><th class="num">Ingreso</th></tr></thead>
                <tbody>
                @foreach($productos as $p)
                    <tr><td>{{ $p->producto }}</td><td class="num">{{ $p->unidades }}</td><td class="num">{{ soles($p->ingreso) }}</td></tr>
                @endforeach
                </tbody>
            </table>
        </div>
    </section>
</div>
@endsection
