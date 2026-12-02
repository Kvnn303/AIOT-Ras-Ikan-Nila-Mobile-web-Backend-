<x-layouts.app title="Ubah Pengguna">
    <x-slot:header>
        Ubah Pengguna
    </x-slot:header>

    @include('web.admin.users._form', [
        'user' => $user,
        'action' => route('web.admin.users.update', $user),
        'method' => 'PUT',
    ])

    <div class="max-w-2xl mt-6" x-data="{ confirmOpen: false }">
        <div class="mb-4">
            <h2 class="text-xl font-semibold text-text">Atur ulang kata sandi</h2>
            <p class="text-sm text-muted mt-0.5">
                Kata sandi lama tidak dapat dilihat. Mengatur ulang kata sandi akan mencabut token API dan sesi web pengguna ini.
            </p>
        </div>

        @if(session('success'))
            <div class="mb-4 p-4 rounded-2xl bg-normal-bg border border-normal/30 text-normal-on text-sm flex items-center gap-2">
                <x-icon name="check-circle" size="w-4 h-4" class="text-normal" />
                <span>{{ session('success') }}</span>
            </div>
        @endif

        @if(session('error'))
            <div class="mb-4 p-4 rounded-2xl bg-danger-bg border border-danger/30 text-danger-on text-sm flex items-center gap-2">
                <x-icon name="alert-triangle" size="w-4 h-4" class="text-danger" />
                <span>{{ session('error') }}</span>
            </div>
        @endif

        <form id="user-password-reset-form" method="POST" action="{{ route('web.admin.users.password', $user) }}"
              class="bg-surface border border-border rounded-2xl p-5 shadow-2xs space-y-5">
            @csrf
            @method('PATCH')

            <div>
                <label for="password" class="block text-sm font-medium text-text mb-1">
                    Kata sandi baru <span class="text-danger">*</span>
                </label>
                <input id="password" name="password" type="password" required minlength="8"
                       autocomplete="new-password"
                       class="w-full min-h-11 rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none focus:ring-2 focus:ring-primary {{ $errors->has('password') ? 'border-danger' : 'border-border focus:border-primary' }}">
                <p class="mt-1 text-sm text-muted">Minimal 8 karakter.</p>
                @error('password')
                    <p class="mt-1 text-sm text-danger">{{ $message }}</p>
                @enderror
            </div>

            <div>
                <label for="password_confirmation" class="block text-sm font-medium text-text mb-1">
                    Ulangi kata sandi baru <span class="text-danger">*</span>
                </label>
                <input id="password_confirmation" name="password_confirmation" type="password" required minlength="8"
                       autocomplete="new-password"
                       class="w-full min-h-11 rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none focus:ring-2 focus:ring-primary {{ $errors->has('password') ? 'border-danger' : 'border-border focus:border-primary' }}">
            </div>

            <div class="p-3 rounded-xl bg-warning-bg border border-warning/30 text-sm text-warning-on">
                Setelah kata sandi diatur ulang, pengguna harus login kembali di web dan aplikasi.
            </div>

            <div class="pt-2 flex items-center gap-2">
                <button type="button" @click="confirmOpen = true"
                        class="inline-flex min-h-11 items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-danger-on bg-danger-bg border border-danger hover:opacity-90 transition-colors duration-150">
                    <x-icon name="alert-triangle" size="w-4 h-4" />
                    Atur Ulang Kata Sandi
                </button>
                <a href="{{ route('web.admin.users') }}"
                   class="inline-flex min-h-11 items-center px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition-colors duration-150">
                    Kembali
                </a>
            </div>
        </form>
        <div x-show="confirmOpen" x-transition.opacity.duration.150ms x-cloak
             class="fixed inset-0 z-50 flex items-center justify-center p-4"
             role="dialog" aria-modal="true" aria-labelledby="reset-password-confirm-title"
             id="reset-password-confirm-dialog">
            <div class="app-scrim absolute inset-0" @click="confirmOpen = false"></div>
            <div class="relative w-full max-w-sm rounded-2xl border border-border bg-surface p-5 shadow-lg">
                <div class="flex items-start gap-3">
                    <span class="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-danger/30 bg-danger-bg text-danger">
                        <x-icon name="alert-triangle" size="w-5 h-5" />
                    </span>
                    <div>
                        <h3 id="reset-password-confirm-title" class="text-base font-semibold text-text">Atur ulang kata sandi?</h3>
                        <p class="mt-2 text-sm text-muted">
                            Kata sandi <strong class="text-text">{{ $user->name }}</strong> akan diganti. Token API dan sesi web pengguna akan dicabut.
                        </p>
                    </div>
                </div>
                <div class="mt-5 flex flex-wrap justify-end gap-2">
                    <button type="button" @click="confirmOpen = false"
                            class="min-h-11 px-4 rounded-xl border border-border bg-surface-alt text-xs font-semibold text-muted">
                        Batal
                    </button>
                    <button type="submit" form="user-password-reset-form"
                            class="inline-flex min-h-11 items-center gap-1.5 px-4 rounded-xl border border-danger bg-danger-bg text-xs font-semibold text-danger-on">
                        <x-icon name="alert-triangle" size="w-4 h-4" />
                        Ya, atur ulang
                    </button>
                </div>
            </div>
        </div>
    </div>
</x-layouts.app>
