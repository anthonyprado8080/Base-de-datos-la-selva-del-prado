@extends('errors.minimal')
@section('title', 'No encontrado')
@section('code', '404')
@section('message')
{{ $exception->getMessage() ?: 'La página que buscas no existe.' }}
@endsection
