<x-layouts.app title="Ubah Pengguna">
    <x-slot:header>
        Ubah Pengguna
    </x-slot:header>

    @include('web.admin.users._form', [
        'user' => $user,
        'action' => route('web.admin.users.update', $user),
        'method' => 'PUT',
    ])

    <div class="max-w-2xl mt-6">
        <div class="mb-4">
            <h2 class="text-xl font-bold text-text">Atur Ulang Kata Sandi</h2>
            <p class="text-xs text-muted mt-0.5">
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

        <form method="POST" action="{{ route('web.admin.users.password', $user) }}"
              class="bg-surface border border-border rounded-2xl p-5 shadow-2xs space-y-5">
            @csrf
            @method('PATCH')

            <div>
                <label for="password" class="block text-sm font-medium text-text mb-1">
                    Kata sandi baru <span class="text-danger">*</span>
                </label>
                <input id="password" name="password" type="password" required minlength="8"
                       autocomplete="new-password"
                       class="w-full rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none {{ $errors->has('password') ? 'border-danger' : 'border-border focus:border-primary' }}">
                <p class="mt-1 text-xs text-muted">Minimal 8 karakter.</p>
                @error('password')
                    <p class="mt-1 text-xs text-danger">{{ $message }}</p>
                @enderror
            </div>

            <div>
                <label for="password_confirmation" class="block text-sm font-medium text-text mb-1">
                    Ulangi kata sandi baru <span class="text-danger">*</span>
                </label>
                <input id="password_confirmation" name="password_confirmation" type="password" required minlength="8"
                       autocomplete="new-password"
                       class="w-full rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none {{ $errors->has('password') ? 'border-danger' : 'border-border focus:border-primary' }}">
            </div>

            <div class="p-3 rounded-xl bg-warning-bg border border-warning/30 text-xs text-warning-on">
                Setelah kata sandi diatur ulang, pengguna harus login kembali di web dan aplikasi.
            </div>

            <div class="pt-2 flex items-center gap-2">
                <button type="submit"
                        class="inline-flex items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition">
                    <x-icon name="check-circle" size="w-4 h-4" />
                    Atur Ulang Kata Sandi
                </button>
                <a href="{{ route('web.admin.users') }}"
                   class="inline-flex items-center px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition">
                    Kembali
                </a>
            </div>
        </form>
    </div>
</x-layouts.app>
