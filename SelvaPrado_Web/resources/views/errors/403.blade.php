@extends('errors.minimal')
@section('title', 'Sin acceso')
@section('code', '403')
@section('message')
{{ $exception->getMessage() ?: 'Tu puesto no tiene acceso a esta pantalla.' }}
@endsection
