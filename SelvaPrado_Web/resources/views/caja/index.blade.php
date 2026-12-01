@extends('layouts.app')
@section('titulo', 'Caja')

@section('contenido')
<div class="cabecera">
    <div>
        <h1>Caja</h1>
        <p class="sub">
            @if($turno)
                Turno {{ $turno->id_turno }} abierto por {{ $turno->cajero }} el {{ fecha($turno->fecha_apertura) }}.
            @else
                No hay una caja abierta.
            @endif
        </p>
    </div>
</div>

@if(! $turno)
    <div class="tarjeta" style="max-width: 420px">
        <h2>Abrir caja</h2>
        <form method="POST" action="{{ route('caja.abrir') }}">
            @csrf
            <div class="campo">
                <label for="monto_inicial">Sencillo inicial (S/)</label>
                <input id="monto_inicial" name="monto_inicial" type="number" step="0.10" min="0" value="{{ old('monto_inicial', '100.00') }}" required>
            </div>
            <button class="boton boton-bloque" type="submit">Abrir caja</button>
        </form>
    </div>
@else
    <div class="rejilla rejilla-3" style="margin-bottom: 1rem">
        <div class="kpi"><div class="nombre">Sencillo inicial</div><div class="valor">{{ soles($turno->monto_inicial) }}</div></div>
        <div class="kpi"><div class="nombre">Cobros en efectivo</div><div class="valor">{{ soles($turno->ventas_efectivo) }}</div></div>
        <div class="kpi"><div class="nombre">Ingresos − egresos</div><div class="valor">{{ soles($turno->ingresos - $turno->egresos) }}</div></div>
        <div class="kpi"><div class="nombre">Efectivo esperado en caja</div><div class="valor">{{ soles($turno->efectivo_esperado) }}</div></div>
    </div>

    <div class="rejilla rejilla-2">
        <section class="tarjeta">
            <h2>Cuentas por cobrar</h2>
            @if(count($porCobrar))
                <div class="tabla-envoltura">
                    <table>
                        <thead><tr><th>Pedido</th><th>Mesa</th><th>Mozo</th><th class="num">Total</th><th></th></tr></thead>
                        <tbody>
                        @foreach($porCobrar as $p)
                            <tr>
                                <td><a href="{{ route('pedidos.show', $p->id_pedido) }}">{{ $p->id_pedido }}</a></td>
                                <td>{{ $p->numero_mesa ?? 'Llevar' }}</td>
                                <td>{{ $p->mozo }}</td>
                                <td class="num">{{ soles($p->total) }}</td>
                                <td><a class="boton boton-chico boton-azul" href="{{ route('caja.cobro', $p->id_pedido) }}">Cobrar</a></td>
                            </tr>
                        @endforeach
                        </tbody>
                    </table>
                </div>
            @else
                <p class="vacio">No hay cuentas cerradas pendientes de cobro.</p>
            @endif
        </section>

        <section>
            <div class="tarjeta">
                <h2>Ingreso o egreso de efectivo</h2>
                <form method="POST" action="{{ route('caja.movimiento') }}">
                    @csrf
                    <div class="fila-campos">
                        <div class="campo">
                            <label for="tipo">Tipo</label>
                            <select id="tipo" name="tipo"><option value="EGRESO">Egreso</option><option value="INGRESO">Ingreso</option></select>
                        </div>
                        <div class="campo">
                            <label for="monto">Monto (S/)</label>
                            <input id="monto" name="monto" type="number" step="0.10" min="0.10" required>
                        </div>
                    </div>
                    <div class="campo">
                        <label for="concepto">Concepto</label>
                        <input id="concepto" name="concepto" maxlength="150" required placeholder="Ej.: compra de hielo">
                    </div>
                    <button class="boton boton-secundario" type="submit">Registrar</button>
                </form>
                @if(count($movimientos))
                    <div class="tabla-envoltura" style="margin-top: 1rem">
                        <table>
                            <thead><tr><th>Hora</th><th>Concepto</th><th class="num">Monto</th></tr></thead>
                            <tbody>
                            @foreach($movimientos as $mv)
                                <tr>
                                    <td>{{ fecha($mv->fecha, 'd/m H:i') }}</td>
                                    <td>{{ $mv->concepto }}</td>
                                    <td class="num">{{ $mv->tipo === 'EGRESO' ? '−' : '+' }} {{ soles($mv->monto) }}</td>
                                </tr>
                            @endforeach
                            </tbody>
                        </table>
                    </div>
                @endif
            </div>

            <div class="tarjeta">
                <h2>Cerrar caja</h2>
                <p class="sub">Cuenta el efectivo. El sistema compara con los {{ soles($turno->efectivo_esperado) }} esperados.</p>
                <form method="POST" action="{{ route('caja.cerrar') }}" onsubmit="return confirm('¿Cerrar la caja? Luego ya no se podrán anular sus comprobantes.')">
                    @csrf
                    <div class="campo">
                        <label for="monto_contado">Efectivo contado (S/)</label>
                        <input id="monto_contado" name="monto_contado" type="number" step="0.10" min="0" required>
                    </div>
                    <div class="campo">
                        <label for="observacion">Observación</label>
                        <input id="observacion" name="observacion" maxlength="200">
                    </div>
                    <button class="boton boton-ambar" type="submit">Cerrar caja</button>
                </form>
            </div>
        </section>
    </div>
@endif
@endsection
