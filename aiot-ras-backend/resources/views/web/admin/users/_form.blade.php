@php($isEdit = $user !== null)

<div class="max-w-2xl">
    <div class="mb-5">
        <h2 class="text-xl font-bold text-text">{{ $isEdit ? 'Ubah Pengguna' : 'Tambah Pengguna' }}</h2>
        <p class="text-xs text-muted mt-0.5">
            {{ $isEdit
                ? 'Perbarui nama, email, peran, atau status akun. Kata sandi diatur pada bagian terpisah.'
                : 'Lengkapi data pengguna baru. Kata sandi awal ditentukan oleh admin.' }}
        </p>
    </div>

    @if($errors->any())
        <div class="mb-5 p-4 rounded-2xl bg-danger-bg border border-danger/30 text-danger-on text-sm" role="alert">
            <div class="flex items-center gap-2 font-semibold">
                <x-icon name="alert-triangle" size="w-4 h-4" class="text-danger" />
                <span>Periksa kembali isian berikut</span>
            </div>
            <ul class="mt-2 list-disc list-inside space-y-1 text-xs">
                @foreach($errors->all() as $error)
                    <li>{{ $error }}</li>
                @endforeach
            </ul>
        </div>
    @endif

    <form method="POST" action="{{ $action }}" class="bg-surface border border-border rounded-2xl p-5 shadow-2xs space-y-5">
        @csrf
        @if($method !== 'POST')
            @method($method)
        @endif

        <div>
            <label for="name" class="block text-sm font-medium text-text mb-1">
                Nama pengguna <span class="text-danger">*</span>
            </label>
            <input id="name" name="name" type="text" required maxlength="255"
                   value="{{ old('name', $user?->name) }}"
                   autocomplete="name"
                   class="w-full rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none {{ $errors->has('name') ? 'border-danger' : 'border-border focus:border-primary' }}">
            @error('name')
                <p class="mt-1 text-xs text-danger">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label for="email" class="block text-sm font-medium text-text mb-1">
                Email <span class="text-danger">*</span>
            </label>
            <input id="email" name="email" type="email" required maxlength="255"
                   value="{{ old('email', $user?->email) }}"
                   autocomplete="email"
                   class="w-full rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none {{ $errors->has('email') ? 'border-danger' : 'border-border focus:border-primary' }}">
            @error('email')
                <p class="mt-1 text-xs text-danger">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label for="role" class="block text-sm font-medium text-text mb-1">
                Peran <span class="text-danger">*</span>
            </label>
            <select id="role" name="role" required
                    class="w-full rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none {{ $errors->has('role') ? 'border-danger' : 'border-border focus:border-primary' }}">
                <option value="petugas" @selected(old('role', $user?->role ?? 'petugas') === 'petugas')>Petugas</option>
                <option value="admin" @selected(old('role', $user?->role) === 'admin')>Admin</option>
            </select>
            <p class="mt-1 text-xs text-muted">
                Admin dapat mengelola kolam, perangkat, ambang batas, dan pengguna. Petugas hanya memantau data.
            </p>
            @error('role')
                <p class="mt-1 text-xs text-danger">{{ $message }}</p>
            @enderror
        </div>

        @unless($isEdit)
            <div>
                <label for="password" class="block text-sm font-medium text-text mb-1">
                    Kata sandi awal <span class="text-danger">*</span>
                </label>
                <input id="password" name="password" type="password" required minlength="8"
                       autocomplete="new-password"
                       class="w-full rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none {{ $errors->has('password') ? 'border-danger' : 'border-border focus:border-primary' }}">
                <p class="mt-1 text-xs text-muted">Minimal 8 karakter. Sampaikan kepada pengguna melalui saluran aman.</p>
                @error('password')
                    <p class="mt-1 text-xs text-danger">{{ $message }}</p>
                @enderror
            </div>
        @endunless

        <div>
            <label class="inline-flex items-center gap-2.5 cursor-pointer">
                <input type="hidden" name="is_active" value="0">
                <input id="is_active" name="is_active" type="checkbox" value="1"
                       @checked(old('is_active', $user?->is_active ?? true))
                       class="w-4 h-4 rounded border-border text-primary focus:ring-primary">
                <span class="text-sm font-medium text-text">Akun aktif</span>
            </label>
            <p class="mt-1 text-xs text-muted">
                Akun nonaktif tidak dapat login. Menonaktifkan akun mencabut token API dan sesi web yang sedang aktif.
            </p>
            @error('is_active')
                <p class="mt-1 text-xs text-danger">{{ $message }}</p>
            @enderror
        </div>

        <div class="pt-2 flex items-center gap-2">
            <button type="submit"
                    class="inline-flex items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition">
                <x-icon name="check-circle" size="w-4 h-4" />
                Simpan
            </button>
            <a href="{{ route('web.admin.users') }}"
               class="inline-flex items-center px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition">
                Batal
            </a>
        </div>
    </form>
</div>
