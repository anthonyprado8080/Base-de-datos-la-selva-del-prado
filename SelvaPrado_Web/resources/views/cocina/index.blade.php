@extends('layouts.app')
@section('titulo', 'Cocina y bar')

@push('cabecera')
    <meta http-equiv="refresh" content="20">
@endpush

@section('contenido')
<div class="cabecera">
    <div>
        <h1>Comanda</h1>
        <p class="sub">Pedidos abiertos por preparar. Se actualiza cada 20 segundos.</p>
    </div>
</div>

@php($textoBoton = ['EN_PREPARACION' => 'Empezar', 'LISTO' => 'Listo', 'ENTREGADO' => 'Entregado'])
<div class="rejilla rejilla-2">
    @foreach($areas as $area => $lineas)
        <section>
            <h3>{{ $area === 'BAR' ? 'Bar' : 'Cocina' }} ({{ count($lineas) }})</h3>
            <div class="comanda">
                @forelse($lineas as $l)
                    <div class="plato {{ strtolower(str_replace('_', '-', $l->estado_linea)) }}">
                        <div>
                            <div><span class="cantidad">{{ $l->cantidad }}×</span> <strong>{{ $l->producto }}</strong></div>
                            @if($l->observacion)<div class="obs">{{ $l->observacion }}</div>@endif
                            <div class="sub" style="margin: 0; font-size: .82rem">
                                {{ $l->numero_mesa ? 'Mesa ' . $l->numero_mesa : 'Para llevar' }} · pedido {{ $l->id_pedido }}
                                · {{ fecha($l->hora_registro, 'H:i') }}
                                · <span class="{{ estado_clase($l->estado_linea) }}">{{ str_replace('_', ' ', $l->estado_linea) }}</span>
                            </div>
                        </div>
                        @if(isset($siguiente[$l->estado_linea]))
                            @php($proximo = $siguiente[$l->estado_linea])
                            <form method="POST" action="{{ route('cocina.avanzar', $l->id_detalle) }}">
                                @csrf <input type="hidden" name="estado" value="{{ $proximo }}">
                                <button class="boton boton-chico {{ $proximo === 'LISTO' ? '' : 'boton-secundario' }}" type="submit">{{ $textoBoton[$proximo] }}</button>
                            </form>
                        @endif
                    </div>
                @empty
                    <p class="vacio">Nada pendiente.</p>
                @endforelse
            </div>
        </section>
    @endforeach
</div>
@endsection
