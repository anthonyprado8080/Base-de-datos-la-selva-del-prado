<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Validación de forma del cobro. Las reglas del negocio (total exacto, vuelto solo en
 * efectivo, RUC en facturas, caja abierta) las hace cumplir PostgreSQL.
 */
class CobroRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'serie' => ['required', 'string', 'size:4'],
            'cliente_tipo' => ['nullable', 'in:DNI,RUC,CE'],
            'cliente_numero' => ['nullable', 'string', 'max:12', 'required_with:cliente_nombre'],
            'cliente_nombre' => ['nullable', 'string', 'max:150', 'required_with:cliente_numero'],
            'cliente_direccion' => ['nullable', 'string', 'max:200'],
            'pagos' => ['required', 'array', 'min:1', 'max:4'],
            'pagos.*.metodo' => ['nullable', 'string', 'max:30'],
            'pagos.*.monto' => ['nullable', 'numeric', 'min:0'],
            'pagos.*.recibido' => ['nullable', 'numeric', 'min:0'],
            'pagos.*.operacion' => ['nullable', 'string', 'max:30'],
        ];
    }

    public function messages(): array
    {
        return [
            'cliente_numero.required_with' => 'Escribe el número de documento del cliente.',
            'cliente_nombre.required_with' => 'Escribe el nombre o la razón social del cliente.',
            'pagos.*.monto.numeric' => 'Los montos deben ser números.',
            'pagos.*.recibido.numeric' => 'El dinero recibido debe ser un número.',
        ];
    }
}
