<?php

namespace Tests\Feature;

use Tests\TestCase;

/** Pruebas que no necesitan base de datos: acceso y protección de rutas. */
class AccesoTest extends TestCase
{
    public function test_un_visitante_es_enviado_al_ingreso(): void
    {
        $this->get('/')->assertRedirect('/login');
        $this->get('/caja')->assertRedirect('/login');
    }

    public function test_la_pantalla_de_ingreso_se_muestra(): void
    {
        $this->get('/login')->assertOk()->assertSee('Ingresa con tu DNI');
    }

    public function test_el_ingreso_valida_el_formato_del_dni(): void
    {
        $this->from('/login')->post('/login', ['dni' => '123', 'clave' => 'x'])
            ->assertRedirect('/login')
            ->assertSessionHasErrors('dni');
    }
}
