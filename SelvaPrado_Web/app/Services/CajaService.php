<?php

namespace App\Services;

use App\Exceptions\ReglaNegocioException;
use App\Models\Usuario;
use App\Repositories\Contracts\CajaRepositoryInterface;
use App\Repositories\Contracts\CobroRepositoryInterface;
use App\Repositories\Contracts\PedidoRepositoryInterface;

/** Turno de caja y cobro de pedidos. */
class CajaService
{
    public function __construct(
        private CajaRepositoryInterface $caja,
        private CobroRepositoryInterface $cobros,
        private PedidoRepositoryInterface $pedidos,
    ) {
    }

    public function panel(): array
    {
        $turno = $this->caja->turnoAbierto();

        return [
            'turno' => $turno,
            'porCobrar' => $turno ? $this->pedidos->porCobrar() : [],
            'movimientos' => $turno ? $this->caja->movimientos($turno->id_turno) : [],
        ];
    }

    public function abrir(Usuario $cajero, float $montoInicial): void
    {
        $this->caja->abrir($cajero->dni(), $montoInicial);
    }

    public function movimiento(string $tipo, string $concepto, float $monto): void
    {
        $this->caja->registrarMovimiento($tipo, $concepto, $monto);
    }

    public function cerrar(float $montoContado, ?string $observacion): float
    {
        return $this->caja->cerrar($montoContado, $observacion ?: null);
    }

    /** Datos de la pantalla de cobro, o null si el pedido no existe. */
    public function datosCobro(int $idPedido): ?array
    {
        $pedido = $this->pedidos->resumen($idPedido);
        if (! $pedido) {
            return null;
        }
        if ($pedido->estado_pedido !== 'CERRADO') {
            throw new ReglaNegocioException("El pedido {$idPedido} no está listo para cobrar (está {$pedido->estado_pedido}).");
        }

        return [
            'pedido' => $pedido,
            'lineas' => array_values(array_filter(
                $this->pedidos->lineas($idPedido), fn ($l) => $l->estado_linea !== 'ANULADO')),
            'series' => $this->caja->series(),
            'metodos' => $this->caja->metodosPago(),
            'turno' => $this->caja->turnoAbierto(),
        ];
    }

    /**
     * Cobra un pedido. $datos viene validado por CobroRequest.
     * Devuelve el número del comprobante emitido.
     */
    public function cobrar(int $idPedido, array $datos): string
    {
        $idCliente = null;
        if (! empty($datos['cliente_numero'])) {
            $idCliente = $this->cobros->registrarCliente(
                $datos['cliente_tipo'],
                strtoupper(trim($datos['cliente_numero'])),
                trim($datos['cliente_nombre']),
                $datos['cliente_direccion'] ?? null,
            );
        }

        $pagos = [];
        foreach ($datos['pagos'] as $p) {
            if (empty($p['metodo']) || ! isset($p['monto']) || (float) $p['monto'] <= 0) {
                continue;                                   // fila vacía del formulario
            }
            $pago = ['metodo' => $p['metodo'], 'monto' => round((float) $p['monto'], 2)];
            if (isset($p['recibido']) && $p['recibido'] !== '' && $p['recibido'] !== null) {
                $pago['recibido'] = round((float) $p['recibido'], 2);
            }
            if (! empty($p['operacion'])) {
                $pago['operacion'] = trim($p['operacion']);
            }
            $pagos[] = $pago;
        }
        if (! $pagos) {
            throw new ReglaNegocioException('Registra al menos un pago.');
        }

        // Aviso temprano y claro; la base de datos vuelve a comprobarlo al cobrar.
        $total = (float) ($this->pedidos->resumen($idPedido)?->total ?? 0);
        $suma = array_sum(array_column($pagos, 'monto'));
        if (abs($suma - $total) >= 0.005) {
            throw new ReglaNegocioException(sprintf('Los pagos suman %s, pero el total es %s.', soles($suma), soles($total)));
        }

        // La base valida que los pagos sumen el total, que solo el efectivo dé vuelto,
        // que la factura tenga RUC y que haya una caja abierta.
        return $this->cobros->cobrar($idPedido, $datos['serie'], $pagos, $idCliente);
    }

    public function comprobantes(): array
    {
        return $this->cobros->comprobantes();
    }

    public function comprobante(string $numero): ?object
    {
        return $this->cobros->comprobante($numero);
    }

    public function anularComprobante(string $numero, Usuario $admin, string $motivo): void
    {
        $this->cobros->anularComprobante($numero, $admin->dni(), $motivo);
    }
}
