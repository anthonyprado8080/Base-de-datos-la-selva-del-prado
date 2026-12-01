@extends('layouts.app')
@section('titulo', 'Cobrar pedido ' . $pedido->id_pedido)

@section('contenido')
<div class="cabecera">
    <div>
        <a href="{{ route('caja.index') }}">← Caja</a>
        <h1>Cobrar pedido {{ $pedido->id_pedido }} · {{ $pedido->numero_mesa ? 'Mesa ' . $pedido->numero_mesa : 'Para llevar' }}</h1>
        <p class="sub">Atendió {{ $pedido->mozo }}.</p>
    </div>
    <div style="text-align: right">
        <div class="sub" style="margin: 0">Total a cobrar</div>
        <div class="total-grande" id="total" data-total="{{ $pedido->total }}">{{ soles($pedido->total) }}</div>
    </div>
</div>

@unless($turno)
    <div class="aviso aviso-error">No hay una caja abierta. <a href="{{ route('caja.index') }}">Abre la caja</a> antes de cobrar.</div>
@endunless

<form method="POST" action="{{ route('caja.cobrar', $pedido->id_pedido) }}" id="form-cobro">
    @csrf
    <div class="rejilla rejilla-2">
        <section class="tarjeta">
            <h2>Comprobante</h2>
            <div class="campo">
                <label for="serie">Tipo</label>
                <select id="serie" name="serie" required>
                    @foreach($series as $s)
                        <option value="{{ $s->serie }}" data-tipo="{{ $s->tipo_comprobante }}" @selected(old('serie') === $s->serie)>
                            {{ ucfirst(strtolower($s->tipo_comprobante)) }} ({{ $s->serie }})</option>
                    @endforeach
                </select>
            </div>
            <p class="sub" id="ayuda-cliente">Para una boleta, el cliente es opcional hasta S/ 700.</p>
            <div class="fila-campos">
                <div class="campo">
                    <label for="cliente_tipo">Documento</label>
                    <select id="cliente_tipo" name="cliente_tipo">
                        @foreach(['DNI', 'RUC', 'CE'] as $t)
                            <option @selected(old('cliente_tipo') === $t)>{{ $t }}</option>
                        @endforeach
                    </select>
                </div>
                <div class="campo">
                    <label for="cliente_numero">Número</label>
                    <input id="cliente_numero" name="cliente_numero" maxlength="12" inputmode="numeric" value="{{ old('cliente_numero') }}">
                </div>
            </div>
            <div class="campo">
                <label for="cliente_nombre">Nombre o razón social</label>
                <input id="cliente_nombre" name="cliente_nombre" maxlength="150" value="{{ old('cliente_nombre') }}">
            </div>
            <div class="campo">
                <label for="cliente_direccion">Dirección</label>
                <input id="cliente_direccion" name="cliente_direccion" maxlength="200" value="{{ old('cliente_direccion') }}">
            </div>

            <h3 style="margin-top: 1rem">Detalle</h3>
            <div class="tabla-envoltura">
                <table>
                    <tbody>
                    @foreach($lineas as $l)
                        <tr><td>{{ $l->cantidad }} × {{ $l->producto }}</td><td class="num">{{ soles($l->subtotal) }}</td></tr>
                    @endforeach
                    </tbody>
                </table>
            </div>
        </section>

        <section class="tarjeta">
            <h2>Pagos</h2>
            <p class="sub">Puedes combinar métodos. Solo el efectivo da vuelto; con Yape o tarjeta se cobra el monto exacto.</p>
            @for($i = 0; $i < 3; $i++)
                <div class="fila-campos pago" style="margin-bottom: .4rem; {{ $i > 0 && ! old("pagos.$i.monto") ? 'display:none' : '' }}">
                    <div class="campo">
                        <label>Método</label>
                        <select name="pagos[{{ $i }}][metodo]" class="metodo">
                            <option value="">—</option>
                            @foreach($metodos as $m)
                                <option value="{{ $m->nombre_metodo }}" data-efectivo="{{ $m->es_efectivo ? 1 : 0 }}"
                                    @selected(old("pagos.$i.metodo", $i === 0 ? 'Efectivo' : '') === $m->nombre_metodo)>{{ $m->nombre_metodo }}</option>
                            @endforeach
                        </select>
                    </div>
                    <div class="campo">
                        <label>Monto (S/)</label>
                        <input name="pagos[{{ $i }}][monto]" class="monto" type="number" step="0.01" min="0"
                               value="{{ old("pagos.$i.monto", $i === 0 ? number_format($pedido->total, 2, '.', '') : '') }}">
                    </div>
                    <div class="campo campo-recibido">
                        <label>Recibe (S/)</label>
                        <input name="pagos[{{ $i }}][recibido]" class="recibido" type="number" step="0.10" min="0" value="{{ old("pagos.$i.recibido") }}">
                    </div>
                    <div class="campo campo-operacion" style="display: none">
                        <label>N.º operación</label>
                        <input name="pagos[{{ $i }}][operacion]" maxlength="30" value="{{ old("pagos.$i.operacion") }}">
                    </div>
                </div>
            @endfor
            <button type="button" class="boton boton-chico boton-secundario" id="otro-pago">+ Otro método de pago</button>

            <div class="rejilla rejilla-3" style="margin: 1rem 0">
                <div class="kpi"><div class="nombre">Falta pagar</div><div class="valor" id="falta">—</div></div>
                <div class="kpi"><div class="nombre">Vuelto</div><div class="valor" id="vuelto">—</div></div>
            </div>
            <button class="boton boton-azul boton-bloque" type="submit" @disabled(! $turno)>Emitir comprobante y cobrar</button>
        </section>
    </div>
</form>
@endsection

@push('scripts')
<script>
(() => {
    const total = parseFloat(document.getElementById('total').dataset.total);
    const filas = [...document.querySelectorAll('.pago')];
    const soles = v => 'S/ ' + v.toFixed(2);
    const serie = document.getElementById('serie');
    const ayuda = document.getElementById('ayuda-cliente');
    const tipoDoc = document.getElementById('cliente_tipo');

    function actualizar() {
        let pagado = 0, vuelto = 0;
        filas.forEach(f => {
            const opcion = f.querySelector('.metodo').selectedOptions[0];
            const efectivo = opcion && opcion.dataset.efectivo === '1';
            const monto = parseFloat(f.querySelector('.monto').value) || 0;
            const recibido = parseFloat(f.querySelector('.recibido').value) || 0;
            f.querySelector('.campo-recibido').style.display = efectivo ? '' : 'none';
            f.querySelector('.campo-operacion').style.display = opcion && opcion.value && !efectivo ? '' : 'none';
            if (!efectivo) f.querySelector('.recibido').value = '';
            if (opcion && opcion.value) {
                pagado += monto;
                if (efectivo && recibido > monto) vuelto += recibido - monto;
            }
        });
        const falta = Math.round((total - pagado) * 100) / 100;
        document.getElementById('falta').textContent = falta > 0 ? soles(falta) : (falta < 0 ? 'Excede ' + soles(-falta) : 'Completo');
        document.getElementById('vuelto').textContent = soles(vuelto);
        const factura = serie.selectedOptions[0].dataset.tipo === 'FACTURA';
        ayuda.textContent = factura ? 'La factura requiere el RUC y la razón social del cliente.'
                                    : 'Para una boleta, el cliente es opcional hasta S/ 700.';
        if (factura) tipoDoc.value = 'RUC';
    }
    document.getElementById('otro-pago').addEventListener('click', () => {
        const oculta = filas.find(f => f.style.display === 'none');
        if (oculta) oculta.style.display = '';
    });
    document.getElementById('form-cobro').addEventListener('input', actualizar);
    document.getElementById('form-cobro').addEventListener('change', actualizar);
    actualizar();
})();
</script>
@endpush
