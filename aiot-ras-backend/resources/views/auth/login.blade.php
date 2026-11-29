<x-layouts.auth title="Masuk">
    <div class="bg-surface border border-border rounded-2xl shadow-2xs p-6 sm:p-8">
        <!-- Header -->
        <div class="text-center mb-6">
            <div class="flex justify-center mb-3">
                <x-logo size="lg" />
            </div>
            <h1 class="text-xl font-bold text-text">
                Masuk ke AIoT RAS
            </h1>
            <p class="text-xs text-muted mt-1">
                Sistem Pemantauan Kualitas Air Kolam
            </p>
        </div>

        @if($errors->any())
            <div role="alert" class="mb-5 p-3.5 rounded-xl bg-danger-bg border border-danger/30 text-xs text-danger-on">
                <ul class="list-disc list-inside space-y-1">
                    @foreach($errors->all() as $error)
                        <li>{{ $error }}</li>
                    @endforeach
                </ul>
            </div>
        @endif

        <!-- Form Login -->
        <form action="{{ route('login') }}" method="POST" class="space-y-4">
            @csrf

            <!-- Email -->
            <div>
                <label for="email" class="block text-xs font-semibold text-text mb-1.5">
                    Alamat Email
                </label>
                <input type="email"
                       id="email"
                       name="email"
                       value="{{ old('email') }}"
                       required
                       autofocus
                       autocomplete="username"
                       placeholder="nama@ras.local"
                       class="login-input w-full px-3.5 py-2.5 rounded-xl text-sm border border-border bg-surface text-text placeholder:text-muted focus:outline-none focus:ring-2 focus:ring-primary transition">
            </div>

            <!-- Password -->
            <div>
                <label for="password" class="block text-xs font-semibold text-text mb-1.5">
                    Kata Sandi
                </label>
                <input type="password"
                       id="password"
                       name="password"
                       required
                       autocomplete="current-password"
                       placeholder="••••••••"
                       class="login-input w-full px-3.5 py-2.5 rounded-xl text-sm border border-border bg-surface text-text placeholder:text-muted focus:outline-none focus:ring-2 focus:ring-primary transition">
            </div>

            <!-- Remember me -->
            <div class="flex items-center justify-between text-xs">
                <label class="flex items-center gap-2 cursor-pointer text-muted">
                    <input type="checkbox" name="remember" class="rounded text-primary focus:ring-primary bg-surface border-border">
                    <span>Ingat saya di perangkat ini</span>
                </label>
            </div>

            <!-- Submit -->
            <button type="submit"
                    class="w-full py-2.5 px-4 rounded-xl text-sm font-semibold text-primary-contrast bg-primary hover:opacity-90 focus:outline-none focus:ring-2 focus:ring-primary focus:ring-offset-2 transition shadow-2xs">
                Masuk
            </button>
        </form>

        @if(config('services.google.client_id') && config('services.google.client_secret') && config('services.google.redirect'))
            <div class="my-5 flex items-center gap-3 text-xs text-muted" aria-hidden="true">
                <span class="h-px flex-1 bg-border"></span>
                <span>atau</span>
                <span class="h-px flex-1 bg-border"></span>
            </div>
            <a href="{{ route('auth.google.redirect') }}"
               class="flex min-h-11 w-full items-center justify-center gap-2 rounded-xl border border-border bg-surface px-4 py-2.5 text-sm font-semibold text-text hover:bg-surface-alt focus:outline-none focus:ring-2 focus:ring-primary">
                <span aria-hidden="true" class="font-bold">G</span>
                <span>Masuk dengan Google</span>
            </a>
        @endif

        <p class="text-xs text-muted text-center mt-6">
            Akses hanya untuk Petugas dan Administrator terdaftar.
        </p>
    </div>
</x-layouts.auth>
