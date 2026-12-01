@extends('layouts.app')
@section('titulo', 'Personal')

@section('contenido')
<h1>Personal</h1>
<p class="sub">Cada persona entra con su DNI y su propia contraseña; la base registra quién hizo cada operación.</p>

<div class="rejilla rejilla-2">
    <section class="tarjeta tabla-envoltura">
        <table>
            <thead><tr><th>Empleado</th><th>Puesto</th><th>Acceso web</th><th></th></tr></thead>
            <tbody>
            @foreach($empleados as $e)
                <tr @class(['anulada' => ! $e->activo])>
                    <td>{{ $e->nombres }} {{ $e->apellidos }}
                        <div class="sub" style="margin: 0; font-size: .8rem">DNI {{ $e->dni }}</div></td>
                    <td>{{ ucfirst(strtolower($e->rol)) }}</td>
                    <td>
                        @if($e->tiene_acceso)
                            Sí <div class="sub" style="margin: 0; font-size: .78rem">Último ingreso: {{ fecha($e->ultimo_acceso, 'd/m H:i') }}</div>
                        @else
                            <span class="sub">Sin contraseña</span>
                        @endif
                    </td>
                    <td>
                        <details>
                            <summary>Opciones</summary>
                            <form method="POST" action="{{ route('admin.empleados.clave', $e->id_empleado) }}" class="en-linea" style="margin-bottom: .5rem">
                                @csrf
                                <input name="clave" type="password" minlength="8" placeholder="Nueva contraseña" autocomplete="new-password" required>
                                <button class="boton boton-chico boton-secundario" type="submit">Guardar</button>
                            </form>
                            @if($e->id_empleado !== auth()->id())
                                <form method="POST" action="{{ route('admin.empleados.activo', $e->id_empleado) }}">
                                    @csrf <input type="hidden" name="activo" value="{{ $e->activo ? 0 : 1 }}">
                                    <button class="boton boton-chico {{ $e->activo ? 'boton-peligro' : 'boton-secundario' }}" type="submit">
                                        {{ $e->activo ? 'Desactivar' : 'Reactivar' }}</button>
                                </form>
                            @endif
                        </details>
                    </td>
                </tr>
            @endforeach
            </tbody>
        </table>
    </section>

    <section class="tarjeta">
        <h2>Nuevo empleado</h2>
        <form method="POST" action="{{ route('admin.empleados.crear') }}">
            @csrf
            <div class="fila-campos">
                <div class="campo">
                    <label for="dni">DNI</label>
                    <input id="dni" name="dni" maxlength="8" inputmode="numeric" required value="{{ old('dni') }}">
                </div>
                <div class="campo">
                    <label for="rol">Puesto</label>
                    <select id="rol" name="rol">
                        @foreach(['MOZO' => 'Mozo', 'CAJERO' => 'Cajero', 'COCINA' => 'Cocina', 'ADMIN' => 'Administrador'] as $v => $t)
                            <option value="{{ $v }}" @selected(old('rol') === $v)>{{ $t }}</option>
                        @endforeach
                    </select>
                </div>
            </div>
            <div class="fila-campos">
                <div class="campo"><label for="nombres">Nombres</label><input id="nombres" name="nombres" maxlength="60" required value="{{ old('nombres') }}"></div>
                <div class="campo"><label for="apellidos">Apellidos</label><input id="apellidos" name="apellidos" maxlength="60" required value="{{ old('apellidos') }}"></div>
            </div>
            <div class="fila-campos">
                <div class="campo"><label for="telefono">Celular</label><input id="telefono" name="telefono" maxlength="9" inputmode="numeric" value="{{ old('telefono') }}"></div>
                <div class="campo"><label for="clave">Contraseña web</label><input id="clave" name="clave" type="password" minlength="8" autocomplete="new-password"></div>
            </div>
            <button class="boton" type="submit">Registrar empleado</button>
        </form>
    </section>
</div>
@endsection
