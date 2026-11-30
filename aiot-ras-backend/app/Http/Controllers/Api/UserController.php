<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\User\StoreUserRequest;
use App\Http\Requests\User\UpdateUserRequest;
use App\Http\Resources\AdminUserResource;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\UserService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class UserController extends Controller
{
    public function __construct(
        protected UserService $userService
    ) {}

    /**
     * GET /api/users
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $role = is_string($request->query('role')) ? trim($request->query('role')) : null;
        $search = is_string($request->query('search')) ? trim($request->query('search')) : null;

        $users = $this->userService->listUsers($role, $search);

        return $request->is('api/v1/users')
            ? AdminUserResource::collection($users)
            : UserResource::collection($users);
    }

    /**
     * POST /api/users
     */
    public function store(StoreUserRequest $request): JsonResponse
    {
        $user = $this->userService->createUser($request->validated());

        return (new UserResource($user))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * GET /api/users/{user}
     */
    public function show(Request $request, User $user): UserResource
    {
        return $request->is('api/v1/users/*')
            ? new AdminUserResource($user)
            : new UserResource($user);
    }

    /**
     * PUT/PATCH /api/users/{user}
     */
    public function update(UpdateUserRequest $request, User $user): UserResource
    {
        $updatedUser = $this->userService->updateUser(
            $user,
            $request->validated(),
            $request->user()
        );

        return new UserResource($updatedUser);
    }

    /**
     * DELETE /api/users/{user}
     */
    public function destroy(Request $request, User $user): JsonResponse
    {
        $this->userService->deleteUser($user, $request->user());

        return response()->json([
            'message' => 'Pengguna berhasil dihapus.',
        ], 200);
    }
}
