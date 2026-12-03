<x-layouts.app title="Pengguna">
    <x-slot:header>
        Kelola Pengguna
    </x-slot:header>

    <div class="mb-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h2 class="text-xl font-semibold text-text">Manajemen pengguna</h2>
            <p class="text-xs text-muted mt-0.5">
                Tambah, ubah, aktifkan/nonaktifkan, atau atur ulang kata sandi pengguna.
            </p>
            <p class="admin-list-count mt-2 text-xs font-medium text-muted">
                {{ $users->total() }} pengguna dalam hasil ini
            </p>
        </div>

        <a href="{{ route('web.admin.users.create') }}"
           class="inline-flex min-h-11 items-center justify-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition-colors duration-150 shadow-2xs self-start sm:self-auto">
            <x-icon name="users" size="w-4 h-4" />
            Tambah Pengguna
        </a>
    </div>

    <!-- Pencarian & filter -->
    <form method="GET" action="{{ route('web.admin.users') }}"
          class="mb-5 bg-surface border border-border rounded-xl p-4 shadow-2xs flex flex-wrap items-end gap-3">
        <div class="min-w-[12rem] flex-1">
            <label for="q" class="block text-xs font-medium text-text mb-1">Cari nama atau email</label>
            <input id="q" name="q" type="search" value="{{ $search }}"
                   placeholder="Contoh: Ahmad atau ahmad@ras.local"
                   class="w-full min-h-11 rounded-xl border border-border bg-surface px-3 py-2 text-sm text-text placeholder:text-muted focus:border-primary focus:outline-none focus:ring-2 focus:ring-primary">
        </div>

        <div class="min-w-[10rem] flex-1 sm:flex-none sm:w-44">
            <label for="role" class="block text-xs font-medium text-text mb-1">Peran</label>
            <select id="role" name="role"
                    class="w-full min-h-11 rounded-xl border border-border bg-surface px-3 py-2 text-sm text-text focus:border-primary focus:outline-none focus:ring-2 focus:ring-primary">
                <option value="all" @selected($role === 'all')>Semua peran</option>
                <option value="admin" @selected($role === 'admin')>Admin</option>
                <option value="petugas" @selected($role === 'petugas')>Petugas</option>
            </select>
        </div>

        <div class="flex gap-2">
            <button type="submit"
                    class="inline-flex min-h-11 items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition-colors duration-150">
                <x-icon name="activity" size="w-3.5 h-3.5" />
                Cari
            </button>
            <a href="{{ route('web.admin.users') }}"
               class="inline-flex min-h-11 items-center px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition-colors duration-150">
                Atur Ulang
            </a>
        </div>
    </form>

    @if($users->isEmpty())
        <x-empty-state title="Belum ada pengguna"
                       description="Tidak ada pengguna yang cocok dengan pencarian atau filter yang dipilih."
                       icon="users">
            <a href="{{ route('web.admin.users.create') }}"
               class="inline-flex min-h-11 items-center gap-2 mt-4 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition-colors duration-150">
                <x-icon name="users" size="w-4 h-4" />
                Tambah Pengguna
            </a>
        </x-empty-state>
    @else
        <div class="bg-surface border border-border rounded-xl shadow-2xs overflow-hidden">
            <div class="overflow-x-auto">
                <table class="w-full text-sm table-stack">
                    <thead class="bg-surface-alt text-xs text-muted">
                        <tr>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Nama</th>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Email</th>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Peran</th>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Metode login</th>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Status</th>
                            <th scope="col" class="px-4 py-3 text-right font-semibold">Aksi</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-border">
                        @foreach($users as $managedUser)
                            <tr class="hover:bg-surface-alt/50 transition">
                                <td class="px-4 py-3 font-semibold text-text" data-label="Nama">
                                    {{ $managedUser->name }}
                                    @if($managedUser->id === auth()->id())
                                        <span class="ml-1.5 px-2 py-0.5 rounded-full text-xs font-semibold bg-surface-alt text-primary border border-border">
                                            Akun Anda
                                        </span>
                                    @endif
                                </td>
                                <td class="px-4 py-3 text-muted" data-label="Email">{{ $managedUser->email }}</td>
                                <td class="px-4 py-3" data-label="Peran">
                                    @if($managedUser->isAdmin())
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-surface-alt text-primary border border-border">
                                            <x-icon name="users" size="w-3.5 h-3.5" />
                                            <span>Admin</span>
                                        </span>
                                    @else
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-surface-alt text-muted border border-border">
                                            <x-icon name="user" size="w-3.5 h-3.5" />
                                            <span>Petugas</span>
                                        </span>
                                    @endif
                                </td>
                                <td class="px-4 py-3" data-label="Metode login">
                                    <div class="flex flex-wrap items-center gap-1.5">
                                        @if(filled($managedUser->google_id))
                                            <span class="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-medium bg-primary-tint text-primary border border-primary/30">
                                                Google terhubung
                                            </span>
                                        @endif
                                        @if($managedUser->last_login_method === 'google')
                                            <span class="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-medium bg-surface-alt text-text border border-border">
                                                Google
                                            </span>
                                        @elseif($managedUser->last_login_method === 'password')
                                            <span class="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-medium bg-surface-alt text-text border border-border">
                                                Kata sandi
                                            </span>
                                        @else
                                            <span class="text-xs text-muted">Belum pernah masuk</span>
                                        @endif
                                    </div>
                                    @if($managedUser->last_login_at)
                                        <p class="mt-1 text-xs text-muted">
                                            {{ \App\Support\TimeDisplay::wibDateTime($managedUser->last_login_at) }} WIB
                                        </p>
                                    @endif
                                </td>
                                <td class="px-4 py-3" data-label="Status">
                                    @if($managedUser->is_active)
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-normal-bg text-normal-on border border-normal">
                                            <x-icon name="check-circle" size="w-3.5 h-3.5" />
                                            <span>Aktif</span>
                                        </span>
                                    @else
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-offline-bg text-offline-on border border-offline">
                                            <x-icon name="x-circle" size="w-3.5 h-3.5" />
                                            <span>Nonaktif</span>
                                        </span>
                                    @endif
                                </td>
                                <td class="px-4 py-3" data-label="Aksi">
                                    <div class="flex flex-wrap items-center justify-end gap-1.5">
                                        <a href="{{ route('web.admin.users.edit', $managedUser) }}"
                                           class="inline-flex min-h-11 items-center px-3 rounded-lg text-xs font-semibold text-primary bg-surface-alt border border-border hover:text-primary-contrast hover:bg-primary transition-colors duration-150">
                                            Ubah
                                        </a>

                                        @if($managedUser->id === auth()->id())
                                                <span class="inline-flex min-h-11 items-center px-3 rounded-lg text-xs font-medium text-muted">
                                                Akun sendiri
                                            </span>
                                        @else
                                            <div x-data="{ confirmOpen: false }">
                                                <button type="button" @click="confirmOpen = true"
                                                        class="inline-flex min-h-11 items-center gap-1.5 px-3 rounded-lg text-xs font-semibold text-warning-on bg-warning-bg border border-warning hover:opacity-90 transition-colors duration-150">
                                                    <x-icon name="alert-triangle" size="w-4 h-4" />
                                                    {{ $managedUser->is_active ? 'Nonaktifkan' : 'Aktifkan' }}
                                                </button>
                                                <div x-show="confirmOpen" x-transition.opacity.duration.150ms style="display: none;"
                                                     class="fixed inset-0 z-50 flex items-center justify-center p-4"
                                                     role="dialog" aria-modal="true"
                                                     aria-labelledby="user-status-title-{{ $managedUser->id }}">
                                                    <div class="app-scrim absolute inset-0" @click="confirmOpen = false"></div>
                                                    <div class="relative w-full max-w-sm bg-surface border border-border rounded-2xl p-5 shadow-lg">
                                                        <h3 id="user-status-title-{{ $managedUser->id }}" class="text-base font-semibold text-text">
                                                            {{ $managedUser->is_active ? 'Nonaktifkan pengguna?' : 'Aktifkan pengguna?' }}
                                                        </h3>
                                                        <p class="mt-2 text-sm text-muted">
                                                            Status akun <strong class="text-text">{{ $managedUser->name }}</strong> akan diubah menjadi {{ $managedUser->is_active ? 'nonaktif' : 'aktif' }}.
                                                            @if($managedUser->is_active)
                                                                Token API dan sesi web pengguna akan dicabut.
                                                            @endif
                                                        </p>
                                                        <div class="mt-5 flex flex-wrap justify-end gap-2">
                                                            <button type="button" @click="confirmOpen = false"
                                                                    class="min-h-11 px-4 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border">
                                                                Batal
                                                            </button>
                                                            <form method="POST" data-submit-feedback action="{{ route('web.admin.users.status', $managedUser) }}">
                                                                @csrf
                                                                @method('PATCH')
                                                                <button type="submit"
                                                                        class="inline-flex min-h-11 items-center gap-1.5 px-4 rounded-xl text-xs font-semibold text-warning-on bg-warning-bg border border-warning">
                                                                    <x-icon name="alert-triangle" size="w-4 h-4" />
                                                                    {{ $managedUser->is_active ? 'Nonaktifkan pengguna' : 'Aktifkan pengguna' }}
                                                                </button>
                                                            </form>
                                                        </div>
                                                    </div>
                                                </div>
                                            </div>

                                            <div x-data="{ confirmOpen: false }">
                                                <button type="button"
                                                        @click="confirmOpen = true"
                                                        class="inline-flex min-h-11 items-center gap-1.5 px-3 rounded-lg text-xs font-semibold text-danger-on bg-danger-bg border border-danger hover:opacity-90 transition-colors duration-150">
                                                    <x-icon name="alert-triangle" size="w-4 h-4" />
                                                    Hapus
                                                </button>

                                                <div x-show="confirmOpen"
                                                     x-transition.opacity.duration.150ms
                                                     style="display: none;"
                                                     class="fixed inset-0 z-50 flex items-center justify-center p-4"
                                                     role="dialog" aria-modal="true"
                                                     aria-labelledby="delete-user-title-{{ $managedUser->id }}">
                                                    <div class="app-scrim absolute inset-0" @click="confirmOpen = false"></div>

                                                    <div class="relative w-full max-w-sm bg-surface border border-border rounded-2xl p-5 shadow-lg">
                                                        <div class="flex items-start gap-3">
                                                            <div class="w-10 h-10 shrink-0 rounded-xl bg-danger-bg text-danger flex items-center justify-center border border-danger/30">
                                                                <x-icon name="alert-triangle" size="w-5 h-5" />
                                                            </div>
                                                            <div>
                                                                <h3 id="delete-user-title-{{ $managedUser->id }}" class="text-base font-semibold text-text">
                                                                    Hapus pengguna?
                                                                </h3>
                                                                <p class="text-sm text-muted mt-1 leading-relaxed">
                                                                    Pengguna <strong class="text-text">{{ $managedUser->name }}</strong> akan dihapus permanen.
                                                                    Token API dan seluruh sesi web pengguna tersebut langsung dicabut.
                                                                </p>
                                                            </div>
                                                        </div>

                                                        <div class="mt-5 flex items-center justify-end gap-2">
                                                            <button type="button" @click="confirmOpen = false"
                                                                    class="min-h-11 px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition-colors duration-150">
                                                                Batal
                                                            </button>
                                                            <form method="POST" data-submit-feedback action="{{ route('web.admin.users.destroy', $managedUser) }}">
                                                                @csrf
                                                                @method('DELETE')
                                                                <button type="submit"
                                                                        class="inline-flex min-h-11 items-center gap-1.5 px-4 py-2 rounded-xl text-xs font-semibold text-danger-on bg-danger-bg border border-danger hover:opacity-90 transition-colors duration-150">
                                                                    <x-icon name="alert-triangle" size="w-4 h-4" />
                                                                    Hapus Pengguna
                                                                </button>
                                                            </form>
                                                        </div>
                                                    </div>
                                                </div>
                                            </div>
                                        @endif
                                    </div>
                                </td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
        </div>

        <div class="mt-4">
            {{ $users->links() }}
        </div>
    @endif
</x-layouts.app>
