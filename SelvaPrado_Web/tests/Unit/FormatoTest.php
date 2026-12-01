<?php

namespace Tests\Unit;

use PHPUnit\Framework\TestCase;

class FormatoTest extends TestCase
{
    public function test_soles_formatea_con_dos_decimales(): void
    {
        $this->assertSame('S/ 1,234.50', soles(1234.5));
        $this->assertSame('S/ 0.00', soles(null));
    }

    public function test_estado_clase_genera_la_clase_css(): void
    {
        $this->assertSame('etiqueta etiqueta-por-cobrar', estado_clase('POR COBRAR'));
        $this->assertSame('etiqueta etiqueta-en-preparacion', estado_clase('EN_PREPARACION'));
    }
}
