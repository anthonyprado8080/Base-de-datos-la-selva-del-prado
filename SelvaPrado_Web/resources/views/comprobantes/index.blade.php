@extends('layouts.app')
@section('titulo', 'Comprobantes')

@section('contenido')
<h1>Comprobantes</h1>
<p class="sub">Últimos 200 comprobantes emitidos.@if(auth()->user()->tieneRol('ADMIN')) Solo se anulan los de la caja abierta.@endif</p>

<div class="tarjeta tabla-envoltura">
    <table>
        <thead>
        <tr><th>Número</th><th>Fecha</th><th>Mesa</th><th>Cliente</th><th>Pago</th><th class="num">Total</th><th>Estado</th><th></th></tr>
        </thead>
        <tbody>
        @forelse($comprobantes as $c)
            <tr>
                <td><a href="{{ route('comprobantes.show', $c->numero_comprobante) }}">{{ $c->numero_comprobante }}</a>
                    <div class="sub" style="margin: 0; font-size: .78rem">{{ ucfirst(strtolower($c->tipo_comprobante)) }}</div></td>
                <td>{{ fecha($c->fecha_emision, 'd/m/Y H:i') }}</td>
                <td>{{ $c->numero_mesa ?? 'Llevar' }}</td>
                <td>{{ $c->cliente ?? '—' }}</td>
                <td>{{ $c->metodos_pago }}</td>
                <td class="num">{{ soles($c->total_pagar) }}</td>
                <td><span class="{{ estado_clase($c->estado) }}">{{ $c->estado }}</span></td>
                <td>
                    @if($c->estado === 'EMITIDO' && auth()->user()->tieneRol('ADMIN'))
                        <details>
                            <summary>Anular</summary>
                            <form method="POST" action="{{ route('comprobantes.anular', $c->numero_comprobante) }}" class="en-linea">
                                @csrf
                                <input name="motivo" maxlength="150" placeholder="Motivo" required>
                                <button class="boton boton-chico boton-peligro" type="submit">Anular</button>
                            </form>
                        </details>
                    @endif
                </td>
            </tr>
        @empty
            <tr><td colspan="8" class="vacio">Aún no hay comprobantes.</td></tr>
        @endforelse
        </tbody>
    </table>
</div>
@endsection
