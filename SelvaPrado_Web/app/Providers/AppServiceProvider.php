<?php

namespace App\Providers;

use App\Repositories\Contracts;
use App\Repositories\Pg;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Capa de datos: cada contrato se resuelve con su implementación para PostgreSQL.
     * Para cambiar de motor o probar con datos falsos basta con cambiar este mapa.
     */
    public array $bindings = [
        Contracts\EmpleadoRepositoryInterface::class => Pg\EmpleadoRepository::class,
        Contracts\MesaRepositoryInterface::class => Pg\MesaRepository::class,
        Contracts\CartaRepositoryInterface::class => Pg\CartaRepository::class,
        Contracts\PedidoRepositoryInterface::class => Pg\PedidoRepository::class,
        Contracts\CocinaRepositoryInterface::class => Pg\CocinaRepository::class,
        Contracts\CajaRepositoryInterface::class => Pg\CajaRepository::class,
        Contracts\CobroRepositoryInterface::class => Pg\CobroRepository::class,
        Contracts\ReporteRepositoryInterface::class => Pg\ReporteRepository::class,
    ];

    public function register(): void
    {
    }

    public function boot(): void
    {
        if ($this->app->environment('production')) {
            URL::forceScheme('https');
        }
    }
}
