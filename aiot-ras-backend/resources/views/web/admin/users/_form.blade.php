@php($isEdit = $user !== null)

<div class="max-w-2xl">
    <div class="mb-5">
        <h2 class="text-xl font-semibold text-text">{{ $isEdit ? 'Ubah pengguna' : 'Tambah pengguna' }}</h2>
        <p class="text-sm text-muted mt-0.5">
            {{ $isEdit
                ? 'Perbarui nama, email, peran, atau status akun. Kata sandi diatur pada bagian terpisah.'
                : 'Lengkapi data pengguna baru. Kata sandi awal ditentukan oleh admin.' }}
        </p>
    </div>

    @if($errors->any())
        <div class="mb-5 p-4 rounded-2xl bg-danger-bg border border-danger/30 text-danger-on text-sm" role="alert" data-error-summary>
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

    <form method="POST" action="{{ $action }}" data-submit-feedback data-unsaved-form aria-busy="false" class="bg-surface border border-border rounded-2xl p-5 shadow-2xs space-y-5">
        @csrf
        @if($method !== 'POST')
            @method($method)
        @endif

        <fieldset class="space-y-4 rounded-xl border border-border p-4">
            <legend class="px-1 text-sm font-semibold text-text">Profil pengguna</legend>
            <div>
                <label for="name" class="block text-sm font-medium text-text mb-1">
                    Nama pengguna <span class="text-danger">*</span>
                </label>
                <input id="name" name="name" type="text" required maxlength="255"
                       value="{{ old('name', $user?->name) }}"
                       @if($errors->has('name')) aria-invalid="true" @endif
                       autocomplete="name"
                       class="w-full min-h-11 rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none focus:ring-2 focus:ring-primary {{ $errors->has('name') ? 'border-danger' : 'border-border focus:border-primary' }}">
                @error('name')
                    <p class="mt-1 text-sm text-danger">{{ $message }}</p>
                @enderror
            </div>

            <div>
                <label for="email" class="block text-sm font-medium text-text mb-1">
                    Email <span class="text-danger">*</span>
                </label>
                <input id="email" name="email" type="email" required maxlength="255"
                       value="{{ old('email', $user?->email) }}"
                       @if($errors->has('email')) aria-invalid="true" @endif
                       autocomplete="email"
                       class="w-full min-h-11 rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none focus:ring-2 focus:ring-primary {{ $errors->has('email') ? 'border-danger' : 'border-border focus:border-primary' }}">
                @error('email')
                    <p class="mt-1 text-sm text-danger">{{ $message }}</p>
                @enderror
            </div>

            <div>
                <label for="role" class="block text-sm font-medium text-text mb-1">
                    Peran <span class="text-danger">*</span>
                </label>
                <select id="role" name="role" required
                        @if($errors->has('role')) aria-invalid="true" @endif
                        class="w-full min-h-11 rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none focus:ring-2 focus:ring-primary {{ $errors->has('role') ? 'border-danger' : 'border-border focus:border-primary' }}">
                    <option value="petugas" @selected(old('role', $user?->role ?? 'petugas') === 'petugas')>Petugas</option>
                    <option value="admin" @selected(old('role', $user?->role) === 'admin')>Admin</option>
                </select>
                <p class="mt-1 text-sm text-muted">
                    Admin dapat mengelola kolam, perangkat, ambang batas, dan pengguna. Petugas hanya memantau data.
                </p>
                @error('role')
                    <p class="mt-1 text-sm text-danger">{{ $message }}</p>
                @enderror
            </div>
        </fieldset>

        @unless($isEdit)
            <fieldset class="space-y-3 rounded-xl border border-border p-4">
                <legend class="px-1 text-sm font-semibold text-text">Kata sandi awal</legend>
                <div>
                    <label for="password" class="block text-sm font-medium text-text mb-1">
                        Kata sandi awal <span class="text-danger">*</span>
                    </label>
                    <input id="password" name="password" type="password" required minlength="8"
                           @if($errors->has('password')) aria-invalid="true" @endif
                           autocomplete="new-password"
                           class="w-full min-h-11 rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none focus:ring-2 focus:ring-primary {{ $errors->has('password') ? 'border-danger' : 'border-border focus:border-primary' }}">
                    <p class="mt-1 text-sm text-muted">Minimal 8 karakter. Sampaikan kepada pengguna melalui saluran aman.</p>
                    @error('password')
                        <p class="mt-1 text-sm text-danger">{{ $message }}</p>
                    @enderror
                </div>
            </fieldset>
        @endunless

        <fieldset class="rounded-xl border border-border p-4">
            <legend class="px-1 text-sm font-semibold text-text">Status akun</legend>
            <div>
                <label class="inline-flex min-h-11 items-center gap-2.5 cursor-pointer">
                    <input type="hidden" name="is_active" value="0">
                    <input id="is_active" name="is_active" type="checkbox" value="1"
                           @if($errors->has('is_active')) aria-invalid="true" @endif
                           @checked(old('is_active', $user?->is_active ?? true))
                           class="w-4 h-4 rounded border-border text-primary focus:ring-primary">
                    <span class="text-sm font-medium text-text">Akun aktif</span>
                </label>
                <p class="mt-1 text-sm text-muted">
                    Akun nonaktif tidak dapat login. Menonaktifkan akun mencabut token API dan sesi web yang sedang aktif.
                </p>
                @error('is_active')
                    <p class="mt-1 text-sm text-danger">{{ $message }}</p>
                @enderror
            </div>
        </fieldset>

        <div class="pt-2 flex items-center gap-2">
            <button type="submit"
                    class="inline-flex min-h-11 items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition-colors duration-150">
                <x-icon name="check-circle" size="w-4 h-4" />
                Simpan
            </button>
            <a href="{{ route('web.admin.users') }}"
               class="inline-flex min-h-11 items-center px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition-colors duration-150">
                Batal
            </a>
        </div>
    </form>
</div>
