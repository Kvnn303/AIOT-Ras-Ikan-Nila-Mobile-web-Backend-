<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Resources\UserResource;
use App\Services\AuthService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuthController extends Controller
{
    public function __construct(
        protected AuthService $authService
    ) {}

    /**
     * POST /api/login
     */
    public function login(LoginRequest $request): JsonResponse
    {
        $result = $this->authService->login(
            $request->validated('email'),
            $request->validated('password')
        );

        if ($result['status'] !== 200) {
            $code = $result['status'] === 401 ? 'unauthenticated' : 'forbidden';

            return response()->json([
                'message' => $result['message'],
                'code' => $code,
            ], $result['status']);
        }

        return response()->json([
            'token' => $result['token'],
            'user' => new UserResource($result['user']),
        ], 200);
    }

    /**
     * POST /api/logout (auth:sanctum)
     */
    public function logout(Request $request): JsonResponse
    {
        $this->authService->logout($request->user());

        return response()->json([
            'message' => 'Berhasil logout.',
        ], 200);
    }

    /**
     * GET /api/me (auth:sanctum)
     */
    public function me(Request $request): JsonResponse
    {
        return response()->json(
            new UserResource($request->user()),
            200
        );
    }
}
