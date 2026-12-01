<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class LoginRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'dni' => ['required', 'digits:8'],
            'clave' => ['required', 'string'],
        ];
    }

    public function messages(): array
    {
        return [
            'dni.required' => 'Escribe tu DNI.',
            'dni.digits' => 'El DNI tiene 8 dígitos.',
            'clave.required' => 'Escribe tu contraseña.',
        ];
    }
}
