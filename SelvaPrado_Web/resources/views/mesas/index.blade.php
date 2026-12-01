@extends('layouts.app')
@section('titulo', 'Mesas')

@push('cabecera')
    <meta http-equiv="refresh" content="60">
@endpush

@section('contenido')
@php($puedeAtender = auth()->user()->tieneRol('MOZO', 'ADMIN'))
<div class="cabecera">
    <div>
        <h1>Mesas</h1>
        <p class="sub">Se actualiza cada minuto. Toca una mesa libre para abrir un pedido.</p>
    </div>
    @if($puedeAtender)
        <form method="POST" action="{{ route('pedidos.abrir') }}">
            @csrf
            <button class="boton boton-ambar" type="submit">+ Pedido para llevar</button>
        </form>
    @endif
</div>

<div class="mesas">
    @foreach($mesas as $m)
        @php($clase = 'mesa-' . strtolower(str_replace(' ', '-', $m->estado)))
        <div class="mesa {{ $clase }}">
            <div class="en-linea" style="justify-content: space-between">
                <span class="numero">{{ $m->numero_mesa }}</span>
                <span class="{{ estado_clase($m->estado) }}">{{ $m->estado }}</span>
            </div>
            <div class="detalle">{{ $m->capacidad }} personas</div>
            @if($m->id_pedido)
                <div class="detalle">Pedido {{ $m->id_pedido }} · {{ $m->mozo }}</div>
                <div><strong>{{ soles($m->total) }}</strong></div>
                <div class="acciones en-linea">
                    <a class="boton boton-chico boton-secundario" href="{{ route('pedidos.show', $m->id_pedido) }}">Ver pedido</a>
                    @if($m->estado === 'POR COBRAR' && auth()->user()->tieneRol('CAJERO', 'ADMIN'))
                        <a class="boton boton-chico boton-azul" href="{{ route('caja.cobro', $m->id_pedido) }}">Cobrar</a>
                    @endif
                </div>
            @elseif($m->estado === 'LIBRE' && $puedeAtender)
                <form method="POST" action="{{ route('pedidos.abrir') }}">
                    @csrf
                    <input type="hidden" name="mesa" value="{{ $m->numero_mesa }}">
                    <button class="boton boton-chico boton-bloque" type="submit">Abrir pedido</button>
                </form>
            @endif
        </div>
    @endforeach
</div>

@if(count($paraLlevar))
    <h2 style="margin-top: 2rem">Pedidos para llevar</h2>
    <div class="tarjeta tabla-envoltura">
        <table>
            <thead><tr><th>Pedido</th><th>Mozo</th><th>Estado</th><th class="num">Total</th><th></th></tr></thead>
            <tbody>
            @foreach($paraLlevar as $p)
                <tr>
                    <td>{{ $p->id_pedido }}</td>
                    <td>{{ $p->mozo }}</td>
                    <td><span class="{{ estado_clase($p->estado_pedido) }}">{{ $p->estado_pedido }}</span></td>
                    <td class="num">{{ soles($p->total) }}</td>
                    <td><a href="{{ route('pedidos.show', $p->id_pedido) }}">Ver</a></td>
                </tr>
            @endforeach
            </tbody>
        </table>
    </div>
@endif
@endsection
