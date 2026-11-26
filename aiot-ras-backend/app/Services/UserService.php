<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Validation\ValidationException;

class UserService
{
    /**
     * Mengambil daftar pengguna dengan filter dan paginasi.
     */
    public function listUsers(?string $role = null, ?string $search = null, int $perPage = 15): LengthAwarePaginator
    {
        $query = User::query();

        if (! empty($role)) {
            $query->where('role', $role);
        }

        if (! empty($search)) {
            $escapedSearch = addcslashes($search, '%_\\');
            $query->where(function ($q) use ($escapedSearch) {
                $q->where('name', 'like', "%{$escapedSearch}%")
                    ->orWhere('email', 'like', "%{$escapedSearch}%");
            });
        }

        return $query->latest('id')->paginate($perPage);
    }

    /**
     * Membuat pengguna baru.
     */
    public function createUser(array $data): User
    {
        return User::create($data);
    }

    /**
     * Memperbarui data pengguna dengan aturan keamanan akun admin.
     *
     * @throws ValidationException
     */
    public function updateUser(User $targetUser, array $data, User $currentUser): User
    {
        // Aturan keamanan: Admin tidak boleh menonaktifkan akunnya sendiri
        if ($targetUser->id === $currentUser->id && array_key_exists('is_active', $data) && ! (bool) $data['is_active']) {
            throw ValidationException::withMessages([
                'is_active' => 'Admin tidak dapat menonaktifkan akunnya sendiri.',
            ]);
        }

        // Aturan keamanan: Admin tidak boleh menurunkan role akunnya sendiri
        if ($targetUser->id === $currentUser->id && isset($data['role']) && $data['role'] !== User::ROLE_ADMIN) {
            throw ValidationException::withMessages([
                'role' => 'Admin tidak dapat menurunkan role akunnya sendiri.',
            ]);
        }

        // Aturan keamanan: jangan sampai tidak ada admin aktif yang tersisa.
        if (array_key_exists('role', $data) && $data['role'] !== User::ROLE_ADMIN) {
            $this->ensureAdminRemains($targetUser, 'role', 'Admin terakhir tidak dapat diturunkan.');
        }

        if (array_key_exists('is_active', $data) && ! (bool) $data['is_active']) {
            $this->ensureAdminRemains($targetUser, 'is_active', 'Admin terakhir tidak dapat dinonaktifkan.');
        }

        return DB::transaction(function () use ($targetUser, $data) {
            $passwordChanged = ! empty($data['password']);

            // Jangan timpa password jika nilainya kosong/null
            if (! $passwordChanged) {
                unset($data['password']);
            }

            $targetUser->update($data);

            // Nonaktif atau kata sandi diatur ulang: cabut token API dan sesi web.
            $deactivated = array_key_exists('is_active', $data) && ! (bool) $data['is_active'];

            if ($deactivated || $passwordChanged) {
                $this->revokeAccess($targetUser);
            }

            return $targetUser->fresh();
        });
    }

    /**
     * Menghapus pengguna dengan aturan keamanan akun admin.
     *
     * @throws ValidationException
     */
    public function deleteUser(User $targetUser, User $currentUser): void
    {
        // Aturan keamanan: Admin tidak boleh menghapus akunnya sendiri
        if ($targetUser->id === $currentUser->id) {
            throw ValidationException::withMessages([
                'user' => 'Admin tidak dapat menghapus akunnya sendiri.',
            ]);
        }

        $this->ensureAdminRemains($targetUser, 'user', 'Admin terakhir tidak dapat dihapus.');

        DB::transaction(function () use ($targetUser) {
            // Cabut seluruh token dan sesi sebelum penghapusan
            $this->revokeAccess($targetUser);

            $targetUser->delete();
        });
    }

    /**
     * Pastikan perubahan pada pengguna tidak menghilangkan admin aktif terakhir.
     *
     * @throws ValidationException
     */
    private function ensureAdminRemains(User $targetUser, string $errorKey, string $message): void
    {
        if (! $targetUser->isAdmin() || ! $targetUser->is_active) {
            return;
        }

        $otherActiveAdmins = User::query()
            ->where('role', User::ROLE_ADMIN)
            ->where('is_active', true)
            ->whereKeyNot($targetUser->getKey())
            ->count();

        if ($otherActiveAdmins === 0) {
            throw ValidationException::withMessages([
                $errorKey => $message,
            ]);
        }
    }

    /**
     * Mencabut akses pengguna: token Sanctum dan sesi web (jika driver database).
     */
    private function revokeAccess(User $user): void
    {
        $user->tokens()->delete();

        $sessionTable = config('session.table', 'sessions');

        if (config('session.driver') === 'database' && Schema::hasTable($sessionTable)) {
            DB::table($sessionTable)->where('user_id', $user->getKey())->delete();
        }
    }
}
