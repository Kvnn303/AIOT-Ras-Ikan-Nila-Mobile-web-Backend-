<?php

namespace App\Http\Controllers\Api\Admin;

use App\Http\Controllers\Controller;
use App\Services\AdminSummaryService;
use Illuminate\Http\JsonResponse;

class AdminSummaryController extends Controller
{
    public function __construct(
        protected AdminSummaryService $summaryService,
    ) {}

    public function __invoke(): JsonResponse
    {
        return response()->json([
            'data' => $this->summaryService->summarize(),
        ]);
    }
}
