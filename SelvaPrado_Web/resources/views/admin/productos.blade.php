@extends('layouts.app')
@section('titulo', 'Carta')

@section('contenido')
<h1>Carta</h1>
<p class="sub">Los productos no se borran: se marcan como no disponibles. Cada cambio de precio queda en el historial.</p>

<div class="rejilla rejilla-2">
    <section class="tarjeta tabla-envoltura">
        <table>
            <thead><tr><th>Producto</th><th>Categoría</th><th>Precio y disponibilidad</th></tr></thead>
            <tbody>
            @foreach($productos as $p)
                <tr @class(['anulada' => false])>
                    <td>{{ $p->nombre }}
                        @unless($p->disponible)<span class="etiqueta etiqueta-anulado">Fuera de carta</span>@endunless
                        <div class="sub" style="margin: 0; font-size: .8rem">{{ $p->descripcion }}</div></td>
                    <td>{{ $p->nombre_categoria }}</td>
                    <td>
                        <form method="POST" action="{{ route('admin.productos.actualizar', $p->id_producto) }}" class="en-linea">
                            @csrf
                            <input name="precio" type="number" step="0.10" min="0.10" value="{{ $p->precio }}" style="max-width: 90px" aria-label="Precio">
                            <label class="casilla"><input type="checkbox" name="disponible" value="1" @checked($p->disponible)> Disponible</label>
                            <button class="boton boton-chico boton-secundario" type="submit">Guardar</button>
                        </form>
                    </td>
                </tr>
            @endforeach
            </tbody>
        </table>
    </section>

    <section class="tarjeta">
        <h2>Nuevo producto</h2>
        <form method="POST" action="{{ route('admin.productos.crear') }}">
            @csrf
            <div class="campo">
                <label for="nombre">Nombre</label>
                <input id="nombre" name="nombre" maxlength="80" required value="{{ old('nombre') }}">
            </div>
            <div class="fila-campos">
                <div class="campo">
                    <label for="id_categoria">Categoría</label>
                    <select id="id_categoria" name="id_categoria">
                        @foreach($categorias as $c)<option value="{{ $c->id_categoria }}">{{ $c->nombre_categoria }}</option>@endforeach
                    </select>
                </div>
                <div class="campo">
                    <label for="precio">Precio con IGV (S/)</label>
                    <input id="precio" name="precio" type="number" step="0.10" min="0.10" required value="{{ old('precio') }}">
                </div>
            </div>
            <div class="campo">
                <label for="descripcion">Descripción</label>
                <input id="descripcion" name="descripcion" maxlength="200" value="{{ old('descripcion') }}">
            </div>
            <button class="boton" type="submit">Agregar a la carta</button>
        </form>
    </section>
</div>
@endsection
