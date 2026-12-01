<?php

namespace App\Http\Controllers;

use App\Services\ReporteService;

class ReporteController extends Controller
{
    public function __construct(private ReporteService $reportes)
    {
    }

    public function index()
    {
        return view('reportes.index', $this->reportes->tablero());
    }
}
