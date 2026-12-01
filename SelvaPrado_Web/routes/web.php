<?php

use App\Http\Controllers\AdministracionController;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\CajaController;
use App\Http\Controllers\CocinaController;
use App\Http\Controllers\ComprobanteController;
use App\Http\Controllers\PedidoController;
use App\Http\Controllers\ReporteController;
use Illuminate\Support\Facades\Route;

// ---------- Acceso ----------
Route::middleware('guest')->group(function () {
    Route::get('/login', [AuthController::class, 'formulario'])->name('login');
    Route::post('/login', [AuthController::class, 'ingresar'])->middleware('throttle:10,1')->name('login.ingresar');
});

Route::middleware('auth')->group(function () {
    Route::get('/', [AuthController::class, 'inicio'])->name('inicio');
    Route::post('/logout', [AuthController::class, 'salir'])->name('logout');

    // ---------- Salón: mozos (y caja/administración para consultar) ----------
    Route::middleware('rol:MOZO,CAJERO,ADMIN')->group(function () {
        Route::get('/mesas', [PedidoController::class, 'mesas'])->name('mesas.index');
        Route::get('/pedidos/{pedido}', [PedidoController::class, 'show'])->whereNumber('pedido')->name('pedidos.show');
    });
    Route::middleware('rol:MOZO,ADMIN')->group(function () {
        Route::post('/pedidos', [PedidoController::class, 'abrir'])->name('pedidos.abrir');
        Route::post('/pedidos/{pedido}/lineas', [PedidoController::class, 'agregar'])->name('pedidos.agregar');
        Route::post('/pedidos/{pedido}/lineas/{linea}/anular', [PedidoController::class, 'anularLinea'])->name('pedidos.anularLinea');
        Route::post('/pedidos/{pedido}/cerrar', [PedidoController::class, 'cerrar'])->name('pedidos.cerrar');
    });

    // ---------- Cocina y bar ----------
    Route::middleware('rol:COCINA,ADMIN')->group(function () {
        Route::get('/cocina', [CocinaController::class, 'index'])->name('cocina.index');
        Route::post('/cocina/lineas/{linea}', [CocinaController::class, 'avanzar'])->name('cocina.avanzar');
    });
    // El mozo marca como ENTREGADO lo que ya sirvió.
    Route::post('/lineas/{linea}/estado', [CocinaController::class, 'avanzar'])
        ->middleware('rol:MOZO,COCINA,ADMIN')->name('lineas.estado');

    // ---------- Caja ----------
    Route::middleware('rol:CAJERO,ADMIN')->group(function () {
        Route::get('/caja', [CajaController::class, 'index'])->name('caja.index');
        Route::post('/caja/abrir', [CajaController::class, 'abrir'])->name('caja.abrir');
        Route::post('/caja/movimientos', [CajaController::class, 'movimiento'])->name('caja.movimiento');
        Route::post('/caja/cerrar', [CajaController::class, 'cerrar'])->name('caja.cerrar');
        Route::get('/caja/cobrar/{pedido}', [CajaController::class, 'cobro'])->name('caja.cobro');
        Route::post('/caja/cobrar/{pedido}', [CajaController::class, 'cobrar'])->name('caja.cobrar');
        Route::post('/pedidos/{pedido}/anular', [PedidoController::class, 'anular'])->name('pedidos.anular');
        Route::get('/comprobantes', [ComprobanteController::class, 'index'])->name('comprobantes.index');
        Route::get('/comprobantes/{numero}', [ComprobanteController::class, 'show'])->name('comprobantes.show');
    });

    // ---------- Administración ----------
    Route::middleware('rol:ADMIN')->group(function () {
        Route::post('/comprobantes/{numero}/anular', [ComprobanteController::class, 'anular'])->name('comprobantes.anular');
        Route::get('/reportes', [ReporteController::class, 'index'])->name('reportes.index');
        Route::get('/admin/productos', [AdministracionController::class, 'productos'])->name('admin.productos');
        Route::post('/admin/productos', [AdministracionController::class, 'crearProducto'])->name('admin.productos.crear');
        Route::post('/admin/productos/{producto}', [AdministracionController::class, 'actualizarProducto'])->name('admin.productos.actualizar');
        Route::get('/admin/empleados', [AdministracionController::class, 'empleados'])->name('admin.empleados');
        Route::post('/admin/empleados', [AdministracionController::class, 'crearEmpleado'])->name('admin.empleados.crear');
        Route::post('/admin/empleados/{empleado}/activo', [AdministracionController::class, 'cambiarActivo'])->name('admin.empleados.activo');
        Route::post('/admin/empleados/{empleado}/clave', [AdministracionController::class, 'cambiarClave'])->name('admin.empleados.clave');
    });
});
