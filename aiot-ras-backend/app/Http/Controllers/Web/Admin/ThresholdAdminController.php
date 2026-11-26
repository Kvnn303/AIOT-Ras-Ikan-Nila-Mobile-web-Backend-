<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Threshold\SaveThresholdRequest;
use App\Services\ThresholdService;
use App\Support\SensorParameter;
use Illuminate\Http\RedirectResponse;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

class ThresholdAdminController extends Controller
{
    public function __construct(private readonly ThresholdService $thresholdService) {}

    /**
     * Tabel ambang batas global per parameter. Tidak ada penambahan parameter
     * dari halaman ini; hanya baris yang sudah ada di tabel thresholds.
     */
    public function index(): View
    {
        $thresholds = $this->thresholdService->listThresholds()->keyBy('parameter');
        $parameters = SensorParameter::all();

        return view('web.admin.thresholds.index', compact('thresholds', 'parameters'));
    }

    public function update(SaveThresholdRequest $request, string $parameter): RedirectResponse
    {
        try {
            $threshold = $this->thresholdService->saveThreshold($parameter, $request->validated());
        } catch (ValidationException $exception) {
            return redirect()
                ->route('web.admin.thresholds')
                ->withErrors($exception->errors())
                ->withInput();
        }

        return redirect()
            ->route('web.admin.thresholds')
            ->with('success', 'Ambang batas '.SensorParameter::label($threshold->parameter).' berhasil disimpan.');
    }
}
