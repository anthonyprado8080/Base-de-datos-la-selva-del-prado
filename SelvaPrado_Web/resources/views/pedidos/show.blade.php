@extends('layouts.app')
@section('titulo', 'Pedido ' . $pedido->id_pedido)

@section('contenido')
@php
    $u = auth()->user();
    $abierto = $pedido->estado_pedido === 'ABIERTO';
    $puedeAtender = $u->tieneRol('MOZO', 'ADMIN');
@endphp
<div class="cabecera">
    <div>
        <a href="{{ route('mesas.index') }}">← Mesas</a>
        <h1>Pedido {{ $pedido->id_pedido }}
            · {{ $pedido->numero_mesa ? 'Mesa ' . $pedido->numero_mesa : 'Para llevar' }}</h1>
        <p class="sub">
            <span class="{{ estado_clase($pedido->estado_pedido) }}">{{ $pedido->estado_pedido }}</span>
            · {{ $pedido->mozo }} · abierto {{ fecha($pedido->fecha_hora_apertura, 'd/m H:i') }}
            @if($pedido->fecha_hora_cierre) · cerrado {{ fecha($pedido->fecha_hora_cierre, 'd/m H:i') }} @endif
        </p>
        @if($pedido->motivo_anulacion)
            <p class="sub">Motivo de anulación: {{ $pedido->motivo_anulacion }}</p>
        @endif
    </div>
    <div style="text-align: right">
        <div class="sub" style="margin: 0">Total</div>
        <div class="total-grande">{{ soles($pedido->total) }}</div>
    </div>
</div>

<div class="rejilla rejilla-2">
    <section class="tarjeta">
        <h2>Consumo</h2>
        @if(count($lineas))
            <div class="tabla-envoltura">
                <table>
                    <thead><tr><th>Cant.</th><th>Producto</th><th>Estado</th><th class="num">Importe</th><th></th></tr></thead>
                    <tbody>
                    @foreach($lineas as $l)
                        <tr @class(['anulada' => $l->estado_linea === 'ANULADO'])>
                            <td>{{ $l->cantidad }}</td>
                            <td>
                                {{ $l->producto }}
                                <div class="sub" style="margin: 0; font-size: .8rem">{{ soles($l->precio_unitario) }} c/u
                                    @if($l->observacion) · <strong>{{ $l->observacion }}</strong> @endif</div>
                            </td>
                            <td><span class="{{ estado_clase($l->estado_linea) }}">{{ str_replace('_', ' ', $l->estado_linea) }}</span></td>
                            <td class="num">{{ soles($l->subtotal) }}</td>
                            <td>
                                @if($abierto && $puedeAtender && $l->estado_linea === 'LISTO')
                                    <form method="POST" action="{{ route('lineas.estado', $l->id_detalle) }}">
                                        @csrf <input type="hidden" name="estado" value="ENTREGADO">
                                        <button class="boton boton-chico" type="submit">Servido</button>
                                    </form>
                                @elseif($abierto && $puedeAtender && in_array($l->estado_linea, ['PENDIENTE', 'EN_PREPARACION']))
                                    <form method="POST" action="{{ route('pedidos.anularLinea', [$pedido->id_pedido, $l->id_detalle]) }}"
                                          onsubmit="return confirm('¿Anular {{ $l->producto }}?')">
                                        @csrf <button class="boton boton-chico boton-peligro" type="submit">Anular</button>
                                    </form>
                                @endif
                            </td>
                        </tr>
                    @endforeach
                    </tbody>
                    <tfoot><tr><td colspan="3">Total ({{ $pedido->unidades }} unidades)</td><td class="num">{{ soles($pedido->total) }}</td><td></td></tr></tfoot>
                </table>
            </div>
        @else
            <p class="vacio">Todavía no hay productos en este pedido.</p>
        @endif
    </section>

    <section>
        @if($abierto && $puedeAtender)
            <div class="tarjeta">
                <h2>Agregar producto</h2>
                <form method="POST" action="{{ route('pedidos.agregar', $pedido->id_pedido) }}">
                    @csrf
                    <div class="campo">
                        <label for="id_producto">Producto</label>
                        <select id="id_producto" name="id_producto" required>
                            <option value="">Elige un producto…</option>
                            @foreach($carta as $categoria => $productos)
                                <optgroup label="{{ $categoria }}">
                                    @foreach($productos as $p)
                                        <option value="{{ $p->id_producto }}" @selected(old('id_producto') == $p->id_producto)>
                                            {{ $p->producto }} — {{ soles($p->precio) }}</option>
                                    @endforeach
                                </optgroup>
                            @endforeach
                        </select>
                    </div>
                    <div class="fila-campos">
                        <div class="campo">
                            <label for="cantidad">Cantidad</label>
                            <input id="cantidad" name="cantidad" type="number" min="1" max="99" value="{{ old('cantidad', 1) }}" required>
                        </div>
                        <div class="campo" style="grid-column: span 2">
                            <label for="observacion">Indicación para cocina</label>
                            <input id="observacion" name="observacion" maxlength="150" placeholder="Ej.: sin ají" value="{{ old('observacion') }}">
                        </div>
                    </div>
                    <button class="boton boton-bloque" type="submit">Agregar al pedido</button>
                </form>
            </div>

            <div class="tarjeta">
                <h2>Pedir la cuenta</h2>
                <p class="sub">Al cerrar la cuenta ya no se pueden agregar productos y la mesa pasa a «por cobrar».</p>
                <form method="POST" action="{{ route('pedidos.cerrar', $pedido->id_pedido) }}"
                      onsubmit="return confirm('¿Cerrar la cuenta por {{ soles($pedido->total) }}?')">
                    @csrf
                    <button class="boton boton-ambar boton-bloque" type="submit">Cerrar cuenta</button>
                </form>
            </div>
        @endif

        @if($pedido->estado_pedido === 'CERRADO' && $u->tieneRol('CAJERO', 'ADMIN'))
            <div class="tarjeta">
                <h2>Cobro</h2>
                <a class="boton boton-azul boton-bloque" href="{{ route('caja.cobro', $pedido->id_pedido) }}">Cobrar {{ soles($pedido->total) }}</a>
            </div>
        @endif

        @if(in_array($pedido->estado_pedido, ['ABIERTO', 'CERRADO']) && $u->tieneRol('CAJERO', 'ADMIN'))
            <div class="tarjeta">
                <details>
                    <summary>Anular el pedido completo</summary>
                    <form method="POST" action="{{ route('pedidos.anular', $pedido->id_pedido) }}">
                        @csrf
                        <div class="campo">
                            <label for="motivo">Motivo</label>
                            <input id="motivo" name="motivo" maxlength="150" required placeholder="Ej.: el cliente se retiró">
                        </div>
                        <button class="boton boton-peligro" type="submit">Anular pedido</button>
                    </form>
                </details>
            </div>
        @endif
    </section>
</div>
@endsection
