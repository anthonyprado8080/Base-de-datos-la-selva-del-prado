<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#21503a">
    <title>Ingresar · La Selva del Prado</title>
    <link rel="stylesheet" href="{{ asset('css/app.css') }}">
</head>
<body>
<div class="pantalla-login">
    <form class="caja-login" method="POST" action="{{ route('login.ingresar') }}">
        @csrf
        <h1>La Selva del Prado</h1>
        <p class="sub">Sistema de pedidos y caja. Ingresa con tu DNI.</p>

        @if(session('error'))
            <div class="aviso aviso-error" role="alert">{{ session('error') }}</div>
        @endif
        @if($errors->any())
            <div class="aviso aviso-error" role="alert">{{ $errors->first() }}</div>
        @endif

        <div class="campo">
            <label for="dni">DNI</label>
            <input id="dni" name="dni" inputmode="numeric" maxlength="8" autocomplete="username"
                   value="{{ old('dni') }}" required autofocus>
        </div>
        <div class="campo">
            <label for="clave">Contraseña</label>
            <input id="clave" name="clave" type="password" autocomplete="current-password" required>
        </div>
        <div class="campo">
            <label class="casilla"><input type="checkbox" name="recordar" value="1"> Mantener la sesión abierta</label>
        </div>
        <button class="boton boton-bloque" type="submit">Ingresar</button>
    </form>
</div>
</body>
</html>
