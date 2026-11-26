<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ThresholdResource;
use App\Models\Threshold;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class ThresholdController extends Controller
{
    /**
     * GET /api/thresholds
     * Baca-saja daftar ambang batas global untuk admin dan petugas.
     */
    public function index(): AnonymousResourceCollection
    {
        return ThresholdResource::collection(Threshold::all());
    }
}
