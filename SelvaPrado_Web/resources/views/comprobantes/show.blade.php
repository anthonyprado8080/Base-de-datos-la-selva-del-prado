@extends('layouts.app')
@section('titulo', $c->numero_comprobante)

@section('contenido')
<div class="no-imprimir en-linea" style="justify-content: space-between; margin-bottom: 1rem">
    <a href="{{ route('caja.index') }}">← Caja</a>
    <button class="boton boton-secundario" onclick="window.print()">Imprimir</button>
</div>

<div class="ticket">
    <div class="centro">
        <strong>RECREO TURÍSTICO LA SELVA DEL PRADO</strong><br>
        {{ $c->tipo_comprobante === 'FACTURA' ? 'FACTURA DE VENTA' : 'BOLETA DE VENTA' }}<br>
        <strong>{{ $c->numero_comprobante }}</strong>
        @if($c->estado === 'ANULADO')<br><span class="etiqueta etiqueta-anulado">ANULADO</span>@endif
    </div>
    <hr>
    Fecha: {{ fecha($c->fecha_emision) }}<br>
    {{ $c->numero_mesa ? 'Mesa ' . $c->numero_mesa : 'Para llevar' }} · Atendió: {{ $c->mozo }}<br>
    @if($c->cliente)
        Cliente: {{ $c->cliente }}<br>
        Documento: {{ $c->numero_documento }}<br>
    @endif
    <hr>
    <table>
        <tr><td>Valor de venta</td><td class="num">{{ soles($c->valor_venta) }}</td></tr>
        <tr><td>IGV ({{ rtrim(rtrim(number_format($c->tasa_igv * 100, 2), '0'), '.') }} %)</td><td class="num">{{ soles($c->igv) }}</td></tr>
        <tr><td><strong>TOTAL</strong></td><td class="num"><strong>{{ soles($c->total_pagar) }}</strong></td></tr>
        <tr><td>Pago: {{ $c->metodos_pago }}</td><td class="num">{{ soles($c->monto_recibido) }}</td></tr>
        <tr><td>Vuelto</td><td class="num">{{ soles($c->vuelto) }}</td></tr>
    </table>
    <hr>
    <div class="centro sub" style="margin: 0">Representación interna de la venta. No reemplaza al comprobante electrónico de SUNAT.</div>
</div>
@endsection
