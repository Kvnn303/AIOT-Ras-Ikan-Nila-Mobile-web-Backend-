<x-layouts.auth title="Masuk">
    <div class="rounded-2xl border border-border bg-surface p-6 shadow-sm sm:p-8">
        <header class="mb-6 text-center">
            <div class="mb-3 flex justify-center">
                <x-logo size="lg" />
            </div>
            <h1 class="text-xl font-semibold text-text">Masuk ke AIoT RAS</h1>
            <p class="mt-1 text-sm text-muted">Sistem pemantauan kualitas air kolam</p>
        </header>

        @if($errors->any())
            <div role="alert" data-login-server-errors data-error-summary class="login-server-error mb-5 rounded-xl border border-danger/30 bg-danger-bg p-4 text-sm text-danger-on">
                <p class="mb-1 font-semibold">Tidak dapat masuk</p>
                <ul class="list-inside list-disc space-y-1">
                    @foreach($errors->all() as $error)
                        <li>{{ $error }}</li>
                    @endforeach
                </ul>
            </div>
        @endif

        @if(session('status'))
            <div role="status" data-flash-toast class="mb-5 flex items-start gap-3 rounded-xl border border-normal/30 bg-normal-bg p-4 text-sm text-normal-on">
                <x-icon name="check-circle" size="w-4 h-4" class="mt-0.5 shrink-0 text-normal" />
                <span class="min-w-0 flex-1">{{ session('status') }}</span>
                <button type="button" data-toast-close class="inline-flex min-h-11 min-w-11 shrink-0 items-center justify-center rounded-lg hover:bg-surface/60" aria-label="Tutup pesan">
                    <x-icon name="x" size="w-4 h-4" />
                </button>
            </div>
        @endif

        <div data-login-error-summary role="alert" aria-live="polite" class="hidden"></div>

        @php($googleLoginEnabled = config('services.google.client_id') && config('services.google.client_secret') && config('services.google.redirect'))

        @if($googleLoginEnabled)
            <a href="{{ route('auth.google.redirect') }}"
               data-google-login
               class="flex min-h-11 w-full items-center justify-center gap-3 rounded-xl border border-border bg-surface px-4 py-2 text-sm font-medium text-text transition-colors duration-150 hover:bg-surface-alt focus:outline-none focus-visible:ring-2 focus-visible:ring-primary focus-visible:ring-offset-2">
                <svg aria-hidden="true" class="h-5 w-5 shrink-0" viewBox="0 0 24 24" fill="none">
                    <path d="M12 3.5a8.5 8.5 0 0 1 8.3 6.7" stroke="rgb(66,133,244)" stroke-width="3.5" stroke-linecap="round" />
                    <path d="M20.5 12a8.5 8.5 0 0 1-5.1 7.8" stroke="rgb(52,168,83)" stroke-width="3.5" stroke-linecap="round" />
                    <path d="M15.4 19.8A8.5 8.5 0 0 1 3.9 15.8" stroke="rgb(251,188,5)" stroke-width="3.5" stroke-linecap="round" />
                    <path d="M3.9 15.8A8.5 8.5 0 0 1 12 3.5" stroke="rgb(234,67,53)" stroke-width="3.5" stroke-linecap="round" />
                    <path d="M12 12h8.5" stroke="rgb(66,133,244)" stroke-width="3.5" stroke-linecap="round" />
                </svg>
                <span data-google-login-label>Masuk dengan Google</span>
            </a>
            @if(config('auth.password_login_enabled', true))
                <div class="my-5 flex items-center gap-3 text-sm text-muted" aria-hidden="true">
                    <span class="h-px flex-1 bg-border"></span>
                    <span>atau</span>
                    <span class="h-px flex-1 bg-border"></span>
                </div>
            @endif
        @endif

        @if(config('auth.password_login_enabled', true))
            <form action="{{ route('login') }}" method="POST" data-login-form aria-busy="false" class="space-y-4">
                @csrf

                <div>
                    <label for="email" class="mb-1.5 block text-sm font-medium text-text">Alamat email</label>
                    <input type="email"
                           id="email"
                           name="email"
                           value="{{ old('email') }}"
                           required
                           @if(!$errors->any()) autofocus @endif
                           autocomplete="username"
                           placeholder="nama@ras.local"
                           data-login-field="email"
                           aria-describedby="email-error"
                           @if($errors->has('email')) aria-invalid="true" @endif
                           class="login-input min-h-11 w-full rounded-xl border bg-surface px-3.5 py-2.5 text-sm text-text placeholder:text-muted focus:border-primary focus:outline-none focus-visible:ring-2 focus-visible:ring-primary {{ $errors->has('email') ? 'border-danger' : 'border-border' }}">
                    <p id="email-error" data-login-email-error @if(!$errors->has('email')) hidden @endif class="mt-1.5 flex items-start gap-2 text-sm text-danger">
                        <x-icon name="alert-triangle" size="w-4 h-4" class="mt-0.5 shrink-0" />
                        <span data-login-error-text>@error('email'){{ $message }}@enderror</span>
                    </p>
                </div>

                <div>
                    <label for="password" class="mb-1.5 block text-sm font-medium text-text">Kata sandi</label>
                    <div class="relative">
                    <input type="password"
                           id="password"
                           name="password"
                           required
                           autocomplete="current-password"
                           placeholder="••••••••"
                           data-login-field="password"
                           aria-describedby="password-error caps-lock-warning"
                           @if($errors->has('password')) aria-invalid="true" @endif
                           class="login-input min-h-11 w-full rounded-xl border bg-surface px-3.5 py-2.5 pr-14 text-sm text-text placeholder:text-muted focus:border-primary focus:outline-none focus-visible:ring-2 focus-visible:ring-primary {{ $errors->has('password') ? 'border-danger' : 'border-border' }}">
                    <button type="button" data-password-toggle aria-pressed="false" aria-label="Tampilkan kata sandi"
                            class="absolute right-0 top-0 inline-flex min-h-11 min-w-11 items-center justify-center rounded-lg text-muted hover:bg-surface-alt hover:text-text focus:outline-none focus-visible:ring-2 focus-visible:ring-primary">
                        <x-icon name="eye" size="w-4 h-4" />
                    </button>
                    </div>
                    <p id="password-error" data-login-password-error @if(!$errors->has('password')) hidden @endif class="mt-1.5 flex items-start gap-2 text-sm text-danger">
                        <x-icon name="alert-triangle" size="w-4 h-4" class="mt-0.5 shrink-0" />
                        <span data-login-error-text>@error('password'){{ $message }}@enderror</span>
                    </p>
                    <p id="caps-lock-warning" data-caps-lock-warning hidden aria-live="polite" class="mt-1.5 text-sm text-warning-on">
                        Caps Lock aktif.
                    </p>
                </div>

                <label class="flex min-h-11 cursor-pointer items-center gap-2 text-sm text-muted">
                    <input type="checkbox" name="remember" class="rounded border-border bg-surface text-primary focus:ring-primary">
                    <span>Ingat saya di perangkat ini</span>
                </label>

                <button type="submit" data-login-submit
                        class="inline-flex min-h-11 w-full items-center justify-center rounded-xl bg-primary px-4 py-2.5 text-sm font-semibold text-primary-contrast shadow-sm transition-colors duration-150 hover:opacity-90 focus:outline-none focus-visible:ring-2 focus-visible:ring-primary focus-visible:ring-offset-2">
                    Masuk
                </button>
            </form>
        @else
            <p class="{{ $googleLoginEnabled ? 'mt-4' : '' }} rounded-xl border border-border bg-surface-alt p-3 text-sm text-muted" role="status">
                Masuk dengan email dan kata sandi dinonaktifkan.
                @if($googleLoginEnabled)
                    Gunakan Google untuk melanjutkan.
                @else
                    Hubungi administrator untuk informasi lebih lanjut.
                @endif
            </p>
        @endif

        <p class="mt-6 text-center text-sm text-muted">
            Akses hanya untuk Petugas dan Administrator terdaftar.
        </p>
    </div>
</x-layouts.auth>
