<x-layouts.app title="Perangkat">
    <x-slot:header>
        Kelola Perangkat
    </x-slot:header>

    <div class="mb-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h2 class="text-xl font-semibold text-text">Manajemen perangkat</h2>
            <p class="text-xs text-muted mt-0.5">
                Tambah, ubah, nonaktifkan, atau putar kunci API perangkat pemantau kolam.
            </p>
            <p class="admin-list-count mt-2 text-xs font-medium text-muted">
                {{ $devices->total() }} perangkat dalam hasil ini
            </p>
        </div>

        <a href="{{ route('web.admin.devices.create') }}"
           class="inline-flex min-h-11 items-center justify-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition-colors duration-150 shadow-2xs self-start sm:self-auto">
            <x-icon name="cpu" size="w-4 h-4" />
            Tambah Perangkat
        </a>
    </div>

    @if(session('device_api_key'))
        <div class="mb-5 rounded-2xl border border-warning bg-warning-bg p-5"
             role="alert"
             x-data="{
                 copied: false,
                 copyKey() {
                     const text = this.$refs.keyValue.textContent.trim();
                     if (! text) return;
                     navigator.clipboard.writeText(text).then(() => {
                         this.copied = true;
                     setTimeout(() => { this.copied = false; }, 2000);
                     }).catch(() => {});
                 }
             }">
            <div class="flex items-start gap-3">
                <div class="w-10 h-10 shrink-0 rounded-xl bg-warning-bg text-warning flex items-center justify-center border border-warning/30">
                    <x-icon name="alert-triangle" size="w-5 h-5" />
                </div>

                <div class="min-w-0 flex-1">
            <h3 class="text-base font-semibold text-warning-on">
                        Kunci API {{ session('device_api_key_name') ? '"'.session('device_api_key_name').'"' : 'perangkat' }}
                    </h3>
                    <p class="text-sm text-warning-on mt-1 leading-relaxed">
                        Simpan sekarang. Kunci ini hanya ditampilkan satu kali dan tidak dapat dilihat lagi setelah halaman ini ditinggalkan.
                        Kunci tidak disimpan dalam bentuk asli di basis data.
                    </p>

                    <div class="mt-3 flex flex-col sm:flex-row sm:items-center gap-2">
                        <code x-ref="keyValue"
                              class="flex-1 min-w-0 rounded-xl border border-warning/40 bg-surface px-3 py-3 font-tabular text-sm text-text break-all">{{ session('device_api_key') }}</code>

                        <button type="button" data-device-key-copy
                                @click="copyKey()"
                                class="inline-flex min-h-11 items-center justify-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-warning-on bg-surface border border-warning hover:opacity-90 transition-colors duration-150 shrink-0">
                            <x-icon name="check-circle" size="w-3.5 h-3.5" />
                            <span aria-live="polite">
                                <span x-show="!copied">Salin</span>
                                <span x-show="copied" style="display: none;">Tersalin</span>
                            </span>
                        </button>
                    </div>
                </div>
            </div>
        </div>
    @endif

    <!-- Pencarian & filter -->
    <form method="GET" action="{{ route('web.admin.devices') }}"
          class="mb-5 bg-surface border border-border rounded-xl p-4 shadow-2xs flex flex-wrap items-end gap-3">
        <div class="min-w-[12rem] flex-1">
            <label for="q" class="block text-xs font-medium text-text mb-1">Cari nama perangkat</label>
            <input id="q" name="q" type="search" value="{{ $search }}"
                   placeholder="Contoh: Node Sensor 01"
                   class="w-full min-h-11 rounded-xl border border-border bg-surface px-3 py-2 text-sm text-text placeholder:text-muted focus:border-primary focus:outline-none focus:ring-2 focus:ring-primary">
        </div>

        <div class="min-w-[10rem] flex-1 sm:flex-none sm:w-56">
            <label for="pond_id" class="block text-xs font-medium text-text mb-1">Kolam</label>
            <select id="pond_id" name="pond_id"
                    class="w-full min-h-11 rounded-xl border border-border bg-surface px-3 py-2 text-sm text-text focus:border-primary focus:outline-none focus:ring-2 focus:ring-primary">
                <option value="">Semua kolam</option>
                @foreach($ponds as $pond)
                    <option value="{{ $pond->id }}" @selected($pondId === $pond->id)>{{ $pond->name }}</option>
                @endforeach
            </select>
        </div>

        <div class="flex gap-2">
            <button type="submit"
                    class="inline-flex min-h-11 items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition-colors duration-150">
                <x-icon name="activity" size="w-3.5 h-3.5" />
                Cari
            </button>
            <a href="{{ route('web.admin.devices') }}"
               class="inline-flex min-h-11 items-center px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition-colors duration-150">
                Atur Ulang
            </a>
        </div>
    </form>

    @if($devices->isEmpty())
        <x-empty-state title="Belum ada perangkat"
                       description="Tidak ada perangkat yang cocok dengan pencarian atau filter yang dipilih."
                       icon="cpu">
            <a href="{{ route('web.admin.devices.create') }}"
               class="inline-flex min-h-11 items-center gap-2 mt-4 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition-colors duration-150">
                <x-icon name="cpu" size="w-4 h-4" />
                Tambah Perangkat
            </a>
        </x-empty-state>
    @else
        <div class="bg-surface border border-border rounded-xl shadow-2xs overflow-hidden">
            <div class="overflow-x-auto">
                <table class="w-full text-sm table-stack">
                    <thead class="bg-surface-alt text-xs text-muted">
                        <tr>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Nama</th>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Kolam</th>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Status</th>
                            <th scope="col" class="px-4 py-3 text-left font-semibold">Terakhir Mengirim Data</th>
                            <th scope="col" class="px-4 py-3 text-right font-semibold">Aksi</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-border">
                        @foreach($devices as $device)
                            <tr class="hover:bg-surface-alt/50 transition">
                                <td class="px-4 py-3" data-label="Nama">
                                    <span class="font-semibold text-text block">{{ $device->name }}</span>
                                    @if(! $device->is_active)
                                        <span class="inline-flex items-center gap-1 mt-1 px-2 py-0.5 rounded-full text-xs font-medium bg-offline-bg text-offline-on border border-offline">
                                            <x-icon name="x-circle" size="w-3 h-3" />
                                            <span>Nonaktif</span>
                                        </span>
                                    @endif
                                </td>
                                <td class="px-4 py-3 text-muted" data-label="Kolam">{{ $device->pond?->name ?? '—' }}</td>
                                <td class="px-4 py-3" data-label="Status">
                                    @if($device->isOnline())
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-normal-bg text-normal-on border border-normal">
                                            <x-icon name="check-circle" size="w-3.5 h-3.5" />
                                            <span>Online</span>
                                        </span>
                                    @else
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-medium bg-offline-bg text-offline-on border border-offline">
                                            <x-icon name="wifi-off" size="w-3.5 h-3.5" />
                                            <span>Offline</span>
                                        </span>
                                    @endif
                                </td>
                                <td class="px-4 py-3 font-tabular text-muted" data-label="Terakhir Mengirim Data">
                                    {{ $device->last_seen_at ? \App\Support\TimeDisplay::wibDateTime($device->last_seen_at) : 'Belum pernah' }}
                                </td>
                                <td class="px-4 py-3" data-label="Aksi">
                                    <div class="flex flex-wrap items-center justify-end gap-1.5">
                                        <a href="{{ route('web.admin.devices.edit', $device) }}"
                                           class="inline-flex min-h-11 items-center px-3 rounded-lg text-xs font-semibold text-primary bg-surface-alt border border-border hover:text-primary-contrast hover:bg-primary transition-colors duration-150">
                                            Ubah
                                        </a>

                                        <div x-data="{ confirmOpen: false }">
                                            <button type="button"
                                                    @click="confirmOpen = true"
                                                    class="inline-flex min-h-11 items-center gap-1.5 px-3 rounded-lg text-xs font-semibold text-warning-on bg-warning-bg border border-warning hover:opacity-90 transition-colors duration-150">
                                                <x-icon name="alert-triangle" size="w-4 h-4" />
                                                Putar Kunci
                                            </button>

                                            <div x-show="confirmOpen"
                                                 x-transition.opacity.duration.150ms
                                                 style="display: none;"
                                                 class="fixed inset-0 z-50 flex items-center justify-center p-4"
                                                 role="dialog" aria-modal="true"
                                                 aria-labelledby="rotate-device-title-{{ $device->id }}">
                                                <div class="app-scrim absolute inset-0" @click="confirmOpen = false"></div>

                                                <div class="relative w-full max-w-sm bg-surface border border-border rounded-2xl p-5 shadow-lg">
                                                    <div class="flex items-start gap-3">
                                                        <div class="w-10 h-10 shrink-0 rounded-xl bg-warning-bg text-warning flex items-center justify-center border border-warning/30">
                                                            <x-icon name="alert-triangle" size="w-5 h-5" />
                                                        </div>
                                                        <div>
                                                            <h3 id="rotate-device-title-{{ $device->id }}" class="text-base font-semibold text-text">
                                                                Putar kunci API?
                                                            </h3>
                                                            <p class="text-sm text-muted mt-1 leading-relaxed">
                                                                Kunci lama perangkat <strong class="text-text">{{ $device->name }}</strong> langsung tidak berlaku.
                                                                Perangkat harus memakai kunci baru untuk mengirim data.
                                                            </p>
                                                        </div>
                                                    </div>

                                                    <div class="mt-5 flex items-center justify-end gap-2">
                                                        <button type="button" @click="confirmOpen = false"
                                                                class="min-h-11 px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition-colors duration-150">
                                                            Batal
                                                        </button>
                                                        <form method="POST" data-submit-feedback action="{{ route('web.admin.devices.rotate', $device) }}">
                                                            @csrf
                                                            <button type="submit"
                                                                    class="inline-flex min-h-11 items-center gap-1.5 px-4 py-2 rounded-xl text-xs font-semibold text-warning-on bg-warning-bg border border-warning hover:opacity-90 transition-colors duration-150">
                                                                <x-icon name="alert-triangle" size="w-4 h-4" />
                                                                Putar Kunci
                                                            </button>
                                                        </form>
                                                    </div>
                                                </div>
                                            </div>
                                        </div>

                                        <div x-data="{ confirmOpen: false }">
                                            <button type="button" @click="confirmOpen = true"
                                                    class="inline-flex min-h-11 items-center gap-1.5 px-3 rounded-lg text-xs font-semibold text-warning-on bg-warning-bg border border-warning hover:opacity-90 transition-colors duration-150">
                                                <x-icon name="alert-triangle" size="w-4 h-4" />
                                                {{ $device->is_active ? 'Nonaktifkan' : 'Aktifkan' }}
                                            </button>
                                            <div x-show="confirmOpen" x-transition.opacity.duration.150ms style="display: none;"
                                                 class="fixed inset-0 z-50 flex items-center justify-center p-4"
                                                 role="dialog" aria-modal="true"
                                                 aria-labelledby="device-status-title-{{ $device->id }}">
                                                <div class="app-scrim absolute inset-0" @click="confirmOpen = false"></div>
                                                <div class="relative w-full max-w-sm bg-surface border border-border rounded-2xl p-5 shadow-lg">
                                                    <h3 id="device-status-title-{{ $device->id }}" class="text-base font-semibold text-text">
                                                        {{ $device->is_active ? 'Nonaktifkan perangkat?' : 'Aktifkan perangkat?' }}
                                                    </h3>
                                                    <p class="mt-2 text-sm text-muted">
                                                        Status perangkat <strong class="text-text">{{ $device->name }}</strong> akan diubah menjadi {{ $device->is_active ? 'nonaktif' : 'aktif' }}.
                                                    </p>
                                                    <div class="mt-5 flex flex-wrap justify-end gap-2">
                                                        <button type="button" @click="confirmOpen = false"
                                                                class="min-h-11 px-4 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border">
                                                            Batal
                                                        </button>
                                                        <form method="POST" data-submit-feedback action="{{ route('web.admin.devices.status', $device) }}">
                                                            @csrf
                                                            @method('PATCH')
                                                            <button type="submit"
                                                                    class="inline-flex min-h-11 items-center gap-1.5 px-4 rounded-xl text-xs font-semibold text-warning-on bg-warning-bg border border-warning">
                                                                <x-icon name="alert-triangle" size="w-4 h-4" />
                                                                {{ $device->is_active ? 'Nonaktifkan perangkat' : 'Aktifkan perangkat' }}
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
                                                 aria-labelledby="delete-device-title-{{ $device->id }}">
                                                <div class="app-scrim absolute inset-0" @click="confirmOpen = false"></div>

                                                <div class="relative w-full max-w-sm bg-surface border border-border rounded-2xl p-5 shadow-lg">
                                                    <div class="flex items-start gap-3">
                                                        <div class="w-10 h-10 shrink-0 rounded-xl bg-danger-bg text-danger flex items-center justify-center border border-danger/30">
                                                            <x-icon name="alert-triangle" size="w-5 h-5" />
                                                        </div>
                                                        <div>
                                                            <h3 id="delete-device-title-{{ $device->id }}" class="text-base font-semibold text-text">
                                                                Hapus perangkat?
                                                            </h3>
                                                            <p class="text-sm text-muted mt-1 leading-relaxed">
                                                                Perangkat <strong class="text-text">{{ $device->name }}</strong> akan dihapus permanen.
                                                                Riwayat data bacaan tetap tersimpan, tetapi perangkat tidak dapat mengirim data lagi.
                                                            </p>
                                                        </div>
                                                    </div>

                                                    <div class="mt-5 flex items-center justify-end gap-2">
                                                        <button type="button" @click="confirmOpen = false"
                                                                class="min-h-11 px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition-colors duration-150">
                                                            Batal
                                                        </button>
                                                        <form method="POST" data-submit-feedback action="{{ route('web.admin.devices.destroy', $device) }}">
                                                            @csrf
                                                            @method('DELETE')
                                                            <button type="submit"
                                                                    class="inline-flex min-h-11 items-center gap-1.5 px-4 py-2 rounded-xl text-xs font-semibold text-danger-on bg-danger-bg border border-danger hover:opacity-90 transition-colors duration-150">
                                                                <x-icon name="alert-triangle" size="w-4 h-4" />
                                                                Hapus Perangkat
                                                            </button>
                                                        </form>
                                                    </div>
                                                </div>
                                            </div>
                                        </div>
                                    </div>
                                </td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
        </div>

        <div class="mt-4">
            {{ $devices->links() }}
        </div>
    @endif
</x-layouts.app>
