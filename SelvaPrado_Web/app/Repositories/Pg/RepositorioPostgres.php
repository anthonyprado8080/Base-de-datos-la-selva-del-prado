<?php

namespace App\Repositories\Pg;

use App\Exceptions\ReglaNegocioException;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

/**
 * Base de la capa de datos.
 * Ejecuta las consultas y convierte los errores de PostgreSQL (RAISE EXCEPTION de los
 * triggers y funciones, o restricciones violadas) en ReglaNegocioException con un
 * mensaje que se puede mostrar al usuario.
 */
abstract class RepositorioPostgres
{
    /** Mensajes legibles para las restricciones que el usuario puede provocar. */
    private const RESTRICCIONES = [
        'uq_turno_abierto' => 'Ya hay una caja abierta.',
        'uq_pedido_mesa_abierta' => 'La mesa ya tiene un pedido abierto.',
        'uq_producto_nombre' => 'Ya existe un producto con ese nombre.',
        'uq_empleado_dni' => 'Ya existe un empleado con ese DNI.',
        'uq_comprobante_vigente' => 'El pedido ya tiene un comprobante vigente.',
        'ck_pago_recibido' => 'El dinero recibido no puede ser menor que el monto del pago.',
        'ck_pago_monto' => 'Cada pago debe ser mayor que 0.',
        'ck_detalle_cantidad' => 'La cantidad debe ser mayor que 0.',
        'ck_producto_precio' => 'El precio debe ser mayor que 0.',
        'ck_producto_nombre' => 'Escribe el nombre del producto.',
        'ck_empleado_dni' => 'El DNI debe tener exactamente 8 dígitos.',
        'ck_empleado_telefono' => 'El teléfono debe tener 9 dígitos y empezar en 9.',
        'ck_cliente_telefono' => 'El teléfono debe tener 9 dígitos y empezar en 9.',
        'ck_cliente_documento' => 'El documento no tiene el formato correcto (DNI: 8 dígitos; RUC: 11 dígitos).',
        'ck_cliente_nombre' => 'Escribe el nombre o la razón social del cliente.',
        'ck_turno_inicial' => 'El monto inicial no puede ser negativo.',
        'ck_turno_contado' => 'El monto contado no puede ser negativo.',
        'ck_movimiento_monto' => 'El monto debe ser mayor que 0.',
        'ck_movimiento_concepto' => 'Escribe el concepto del movimiento.',
        'ck_pedido_anulacion' => 'Escribe el motivo de la anulación.',
        'ck_comprobante_anulacion' => 'Escribe el motivo de la anulación.',
    ];

    /** Ejecuta una operación de base de datos traduciendo sus errores de negocio. */
    protected function ejecutar(callable $operacion): mixed
    {
        try {
            return $operacion();
        } catch (QueryException $e) {
            throw $this->traducir($e);
        }
    }

    /** @return array<int, object> */
    protected function filas(string $sql, array $parametros = []): array
    {
        return $this->ejecutar(fn () => DB::select($sql, $parametros));
    }

    protected function fila(string $sql, array $parametros = []): ?object
    {
        return $this->ejecutar(fn () => DB::selectOne($sql, $parametros));
    }

    protected function sentencia(string $sql, array $parametros = []): int
    {
        return $this->ejecutar(fn () => DB::affectingStatement($sql, $parametros));
    }

    private function traducir(QueryException $e): \Throwable
    {
        $estado = (string) ($e->errorInfo[0] ?? $e->getCode());
        $detalle = (string) ($e->errorInfo[2] ?? $e->getMessage());

        // RAISE EXCEPTION de un trigger o una función: el texto ya está pensado para el usuario.
        if ($estado === 'P0001' && preg_match('/ERROR:\s+([^\n]+)/u', $detalle, $m)) {
            return new ReglaNegocioException(trim($m[1]), 0, $e);
        }

        // Restricciones de tabla (únicas, CHECK, claves foráneas) y datos inválidos.
        if (str_starts_with($estado, '23') || str_starts_with($estado, '22')) {
            foreach (self::RESTRICCIONES as $nombre => $mensaje) {
                if (str_contains($detalle, $nombre)) {
                    return new ReglaNegocioException($mensaje, 0, $e);
                }
            }
            return new ReglaNegocioException(match (true) {
                $estado === '23503' => 'El registro relacionado no existe o todavía está en uso.',
                str_starts_with($estado, '22') => 'Uno de los datos no tiene el formato correcto.',
                default => 'La base de datos rechazó la operación por una regla del negocio.',
            }, 0, $e);
        }

        return $e;
    }
}
