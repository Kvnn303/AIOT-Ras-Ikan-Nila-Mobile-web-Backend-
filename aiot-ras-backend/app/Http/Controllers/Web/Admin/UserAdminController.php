<?php

namespace App\Http\Controllers\Web\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\User\StoreUserRequest;
use App\Http\Requests\User\UpdateUserRequest;
use App\Models\User;
use App\Services\UserService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

class UserAdminController extends Controller
{
    public function __construct(private readonly UserService $userService) {}

    /**
     * Daftar pengguna dengan pencarian nama/email, filter peran, dan paginasi.
     */
    public function index(Request $request): View
    {
        $search = trim((string) $request->query('q', ''));
        $role = (string) $request->query('role', 'all');

        $roleFilter = in_array($role, [User::ROLE_ADMIN, User::ROLE_PETUGAS], true) ? $role : null;

        $users = $this->userService
            ->listUsers($roleFilter, $search !== '' ? $search : null, 10)
            ->withQueryString();

        return view('web.admin.users.index', compact('users', 'search', 'role'));
    }

    public function create(): View
    {
        return view('web.admin.users.create');
    }

    public function store(StoreUserRequest $request): RedirectResponse
    {
        $data = $request->validated();
        $data['is_active'] = $request->boolean('is_active');

        $user = $this->userService->createUser($data);

        return redirect()
            ->route('web.admin.users')
            ->with('success', "Pengguna \"{$user->name}\" berhasil ditambahkan.");
    }

    public function edit(User $user): View
    {
        return view('web.admin.users.edit', compact('user'));
    }

    public function update(UpdateUserRequest $request, User $user): RedirectResponse
    {
        $data = [
            'name' => $request->validated('name'),
            'email' => $request->validated('email'),
            'role' => $request->validated('role'),
            'is_active' => $request->boolean('is_active'),
        ];

        try {
            $this->userService->updateUser($user, $data, $request->user());
        } catch (ValidationException $exception) {
            return redirect()
                ->route('web.admin.users.edit', $user)
                ->withErrors($exception->errors())
                ->withInput();
        }

        return redirect()
            ->route('web.admin.users')
            ->with('success', "Pengguna \"{$user->name}\" berhasil diperbarui.");
    }

    /**
     * Membalik status aktif/nonaktif pengguna. Menonaktifkan akun juga
     * mencabut token API dan sesi web pengguna tersebut.
     */
    public function updateStatus(Request $request, User $user): RedirectResponse
    {
        $activating = ! $user->is_active;

        try {
            $this->userService->updateUser($user, ['is_active' => $activating], $request->user());
        } catch (ValidationException $exception) {
            return redirect()
                ->route('web.admin.users')
                ->with('error', $this->firstError($exception));
        }

        $statusText = $activating ? 'diaktifkan' : 'dinonaktifkan';

        return redirect()
            ->route('web.admin.users')
            ->with('success', "Pengguna \"{$user->name}\" berhasil {$statusText}.");
    }

    /**
     * Mengatur ulang kata sandi pengguna. Token API dan sesi web lama dicabut.
     */
    public function resetPassword(Request $request, User $user): RedirectResponse
    {
        $validated = $request->validate([
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ], [
            'password.required' => 'Kata sandi baru wajib diisi.',
            'password.min' => 'Kata sandi baru minimal 8 karakter.',
            'password.confirmed' => 'Konfirmasi kata sandi tidak cocok.',
        ]);

        try {
            $this->userService->updateUser($user, ['password' => $validated['password']], $request->user());
        } catch (ValidationException $exception) {
            return redirect()
                ->route('web.admin.users.edit', $user)
                ->with('error', $this->firstError($exception));
        }

        return redirect()
            ->route('web.admin.users.edit', $user)
            ->with('success', "Kata sandi \"{$user->name}\" berhasil diatur ulang. Token dan sesi lama telah dicabut.");
    }

    public function destroy(Request $request, User $user): RedirectResponse
    {
        try {
            $this->userService->deleteUser($user, $request->user());
        } catch (ValidationException $exception) {
            return redirect()
                ->route('web.admin.users')
                ->with('error', $this->firstError($exception));
        }

        return redirect()
            ->route('web.admin.users')
            ->with('success', "Pengguna \"{$user->name}\" berhasil dihapus.");
    }

    private function firstError(ValidationException $exception): string
    {
        return collect($exception->errors())->flatten()->first() ?? 'Perubahan tidak dapat disimpan.';
    }
}
