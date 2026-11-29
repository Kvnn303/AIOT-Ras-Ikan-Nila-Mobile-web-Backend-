<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\GoogleAuthRejected;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\GoogleLoginRequest;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Resources\UserResource;
use App\Services\AuthService;
use App\Services\GoogleAuthService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuthController extends Controller
{
    public function __construct(
        protected AuthService $authService,
        protected GoogleAuthService $googleAuthService,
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

    /** POST /api/v1/auth/google */
    public function googleLogin(GoogleLoginRequest $request): JsonResponse
    {
        try {
            $user = $this->googleAuthService->authenticateIdToken(
                $request->validated('id_token'),
                $request->ip(),
                $request->userAgent(),
            );
        } catch (GoogleAuthRejected) {
            return response()->json([
                'message' => 'Akun Google ini tidak diizinkan masuk.',
                'code' => 'unauthenticated',
            ], 401);
        }

        return response()->json([
            'token' => $user->createToken('auth_token')->plainTextToken,
            'user' => new UserResource($user),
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
