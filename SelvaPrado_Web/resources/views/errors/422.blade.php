@extends('errors.minimal')
@section('title', 'No permitido')
@section('code', '422')
@section('message')
{{ $exception->getMessage() ?: 'La operación no está permitida.' }}
@endsection
