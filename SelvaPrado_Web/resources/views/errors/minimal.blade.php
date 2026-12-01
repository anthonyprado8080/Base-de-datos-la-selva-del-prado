<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title') · La Selva del Prado</title>
    <link rel="stylesheet" href="{{ asset('css/app.css') }}">
</head>
<body>
<div class="pantalla-login">
    <div class="caja-login" style="text-align: center">
        <h1 style="font-size: 2.4rem; margin-bottom: .2rem">@yield('code')</h1>
        <p class="sub">@yield('message')</p>
        <a class="boton" href="{{ url('/') }}">Volver al inicio</a>
    </div>
</div>
</body>
</html>
