<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#21503a">
    <title>@yield('titulo') · La Selva del Prado</title>
    <link rel="stylesheet" href="{{ asset('css/app.css') }}">
    @stack('cabecera')
</head>
<body>
@php($u = auth()->user())
<header class="barra">
    <div class="interior">
        <a class="marca" href="{{ route('inicio') }}">La Selva <span>del Prado</span></a>
        <nav class="menu">
            @if($u->tieneRol('MOZO', 'CAJERO', 'ADMIN'))
                <a href="{{ route('mesas.index') }}" @class(['activo' => request()->routeIs('mesas.*', 'pedidos.*')])>Mesas</a>
            @endif
            @if($u->tieneRol('COCINA', 'ADMIN'))
                <a href="{{ route('cocina.index') }}" @class(['activo' => request()->routeIs('cocina.*')])>Cocina</a>
            @endif
            @if($u->tieneRol('CAJERO', 'ADMIN'))
                <a href="{{ route('caja.index') }}" @class(['activo' => request()->routeIs('caja.*')])>Caja</a>
                <a href="{{ route('comprobantes.index') }}" @class(['activo' => request()->routeIs('comprobantes.*')])>Comprobantes</a>
            @endif
            @if($u->tieneRol('ADMIN'))
                <a href="{{ route('reportes.index') }}" @class(['activo' => request()->routeIs('reportes.*')])>Reportes</a>
                <a href="{{ route('admin.productos') }}" @class(['activo' => request()->routeIs('admin.productos*')])>Carta</a>
                <a href="{{ route('admin.empleados') }}" @class(['activo' => request()->routeIs('admin.empleados*')])>Personal</a>
            @endif
        </nav>
        <div class="usuario">
            <span class="nombre-usuario">{{ $u->nombre() }} · {{ ucfirst(strtolower($u->rol())) }}</span>
            <form method="POST" action="{{ route('logout') }}">@csrf<button type="submit">Salir</button></form>
        </div>
    </div>
</header>

<main class="contenido">
    @if(session('ok'))
        <div class="aviso aviso-ok" role="status">{{ session('ok') }}</div>
    @endif
    @if(session('error'))
        <div class="aviso aviso-error" role="alert">{{ session('error') }}</div>
    @endif
    @if($errors->any())
        <div class="aviso aviso-error" role="alert">
            Revisa los datos:
            <ul>@foreach($errors->all() as $e)<li>{{ $e }}</li>@endforeach</ul>
        </div>
    @endif

    @yield('contenido')
</main>
@stack('scripts')
</body>
</html>
