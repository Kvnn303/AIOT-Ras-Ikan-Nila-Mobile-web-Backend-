<x-layouts.app title="Perangkat">
    <x-slot:header>
        Kelola Perangkat
    </x-slot:header>

    <div class="mb-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h2 class="text-xl font-bold text-text">Manajemen Perangkat</h2>
            <p class="text-xs text-muted mt-0.5">
                Tambah, ubah, nonaktifkan, atau putar kunci API perangkat pemantau kolam.
            </p>
        </div>

        <a href="{{ route('web.admin.devices.create') }}"
           class="inline-flex items-center justify-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition shadow-2xs self-start sm:self-auto">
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
                         setTimeout(() => { this.copied = false; }, 2500);
                     }).catch(() => {});
                 }
             }">
            <div class="flex items-start gap-3">
                <div class="w-10 h-10 shrink-0 rounded-xl bg-warning-bg text-warning flex items-center justify-center border border-warning/30">
                    <x-icon name="alert-triangle" size="w-5 h-5" />
                </div>

                <div class="min-w-0 flex-1">
                    <h3 class="text-base font-bold text-warning-on">
                        Kunci API {{ session('device_api_key_name') ? '"'.session('device_api_key_name').'"' : 'perangkat' }}
                    </h3>
                    <p class="text-xs text-warning-on mt-1 leading-relaxed">
                        Simpan sekarang. Kunci ini hanya ditampilkan satu kali dan tidak dapat dilihat lagi setelah halaman ini ditinggalkan.
                        Kunci tidak disimpan dalam bentuk asli di basis data.
                    </p>

                    <div class="mt-3 flex flex-col sm:flex-row sm:items-center gap-2">
                        <code x-ref="keyValue"
                              class="flex-1 min-w-0 rounded-xl border border-warning/40 bg-surface px-3 py-2 font-tabular text-xs text-text break-all">{{ session('device_api_key') }}</code>

                        <button type="button"
                                @click="copyKey()"
                                class="inline-flex items-center justify-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-warning-on bg-surface border border-warning hover:opacity-90 transition shrink-0">
                            <x-icon name="check-circle" size="w-3.5 h-3.5" />
                            <span x-show="!copied">Salin</span>
                            <span x-show="copied" style="display: none;">Tersalin</span>
                        </button>
                    </div>
                </div>
            </div>
        </div>
    @endif

    <!-- Pencarian & filter -->
    <form method="GET" action="{{ route('web.admin.devices') }}"
          class="mb-5 bg-surface border border-border rounded-xl p-4 shadow-2xs flex flex-col sm:flex-row sm:items-end gap-3">
        <div class="flex-1">
            <label for="q" class="block text-xs font-medium text-text mb-1">Cari nama perangkat</label>
            <input id="q" name="q" type="search" value="{{ $search }}"
                   placeholder="Contoh: Node Sensor 01"
                   class="w-full rounded-xl border border-border bg-surface px-3 py-2 text-sm text-text placeholder:text-muted focus:border-primary focus:outline-none">
        </div>

        <div class="sm:w-56">
            <label for="pond_id" class="block text-xs font-medium text-text mb-1">Kolam</label>
            <select id="pond_id" name="pond_id"
                    class="w-full rounded-xl border border-border bg-surface px-3 py-2 text-sm text-text focus:border-primary focus:outline-none">
                <option value="">Semua kolam</option>
                @foreach($ponds as $pond)
                    <option value="{{ $pond->id }}" @selected($pondId === $pond->id)>{{ $pond->name }}</option>
                @endforeach
            </select>
        </div>

        <div class="flex gap-2">
            <button type="submit"
                    class="inline-flex items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition">
                <x-icon name="activity" size="w-3.5 h-3.5" />
                Cari
            </button>
            <a href="{{ route('web.admin.devices') }}"
               class="inline-flex items-center px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition">
                Atur Ulang
            </a>
        </div>
    </form>

    @if($devices->isEmpty())
        <x-empty-state title="Belum Ada Perangkat"
                       description="Tidak ada perangkat yang cocok dengan pencarian atau filter yang dipilih."
                       icon="cpu">
            <a href="{{ route('web.admin.devices.create') }}"
               class="inline-flex items-center gap-2 mt-4 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition">
                <x-icon name="cpu" size="w-4 h-4" />
                Tambah Perangkat
            </a>
        </x-empty-state>
    @else
        <div class="bg-surface border border-border rounded-xl shadow-2xs overflow-hidden">
            <div class="overflow-x-auto">
                <table class="w-full text-sm table-stack">
                    <thead class="bg-surface-alt text-[11px] uppercase tracking-wider text-muted">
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
                                        <span class="inline-flex items-center gap-1 mt-1 px-2 py-0.5 rounded-full text-[11px] font-medium bg-offline-bg text-offline-on border border-offline">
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
                                           class="px-2.5 py-1.5 rounded-lg text-xs font-semibold text-primary bg-surface-alt border border-border hover:text-primary-contrast hover:bg-primary transition">
                                            Ubah
                                        </a>

                                        <div x-data="{ confirmOpen: false }">
                                            <button type="button"
                                                    @click="confirmOpen = true"
                                                    class="px-2.5 py-1.5 rounded-lg text-xs font-semibold text-warning bg-warning-bg border border-warning hover:opacity-90 transition">
                                                Putar Kunci
                                            </button>

                                            <div x-show="confirmOpen"
                                                 x-transition.opacity
                                                 style="display: none;"
                                                 class="fixed inset-0 z-50 flex items-center justify-center p-4"
                                                 role="dialog" aria-modal="true"
                                                 aria-labelledby="rotate-device-title-{{ $device->id }}">
                                                <div class="absolute inset-0 bg-black/50" @click="confirmOpen = false"></div>

                                                <div class="relative w-full max-w-sm bg-surface border border-border rounded-2xl p-5 shadow-lg">
                                                    <div class="flex items-start gap-3">
                                                        <div class="w-10 h-10 shrink-0 rounded-xl bg-warning-bg text-warning flex items-center justify-center border border-warning/30">
                                                            <x-icon name="alert-triangle" size="w-5 h-5" />
                                                        </div>
                                                        <div>
                                                            <h3 id="rotate-device-title-{{ $device->id }}" class="text-base font-bold text-text">
                                                                Putar kunci API?
                                                            </h3>
                                                            <p class="text-xs text-muted mt-1 leading-relaxed">
                                                                Kunci lama perangkat <strong class="text-text">{{ $device->name }}</strong> langsung tidak berlaku.
                                                                Perangkat harus memakai kunci baru untuk mengirim data.
                                                            </p>
                                                        </div>
                                                    </div>

                                                    <div class="mt-5 flex items-center justify-end gap-2">
                                                        <button type="button" @click="confirmOpen = false"
                                                                class="px-3 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition">
                                                            Batal
                                                        </button>
                                                        <form method="POST" action="{{ route('web.admin.devices.rotate', $device) }}">
                                                            @csrf
                                                            <button type="submit"
                                                                    class="px-3 py-2 rounded-xl text-xs font-semibold text-warning-on bg-warning-bg border border-warning hover:opacity-90 transition">
                                                                Putar Kunci
                                                            </button>
                                                        </form>
                                                    </div>
                                                </div>
                                            </div>
                                        </div>

                                        <form method="POST" action="{{ route('web.admin.devices.status', $device) }}">
                                            @csrf
                                            @method('PATCH')
                                            <button type="submit"
                                                    class="px-2.5 py-1.5 rounded-lg text-xs font-semibold text-warning bg-warning-bg border border-warning hover:opacity-90 transition">
                                                {{ $device->is_active ? 'Nonaktifkan' : 'Aktifkan' }}
                                            </button>
                                        </form>

                                        <div x-data="{ confirmOpen: false }">
                                            <button type="button"
                                                    @click="confirmOpen = true"
                                                    class="px-2.5 py-1.5 rounded-lg text-xs font-semibold text-danger bg-danger-bg border border-danger hover:opacity-90 transition">
                                                Hapus
                                            </button>

                                            <div x-show="confirmOpen"
                                                 x-transition.opacity
                                                 style="display: none;"
                                                 class="fixed inset-0 z-50 flex items-center justify-center p-4"
                                                 role="dialog" aria-modal="true"
                                                 aria-labelledby="delete-device-title-{{ $device->id }}">
                                                <div class="absolute inset-0 bg-black/50" @click="confirmOpen = false"></div>

                                                <div class="relative w-full max-w-sm bg-surface border border-border rounded-2xl p-5 shadow-lg">
                                                    <div class="flex items-start gap-3">
                                                        <div class="w-10 h-10 shrink-0 rounded-xl bg-danger-bg text-danger flex items-center justify-center border border-danger/30">
                                                            <x-icon name="alert-triangle" size="w-5 h-5" />
                                                        </div>
                                                        <div>
                                                            <h3 id="delete-device-title-{{ $device->id }}" class="text-base font-bold text-text">
                                                                Hapus perangkat?
                                                            </h3>
                                                            <p class="text-xs text-muted mt-1 leading-relaxed">
                                                                Perangkat <strong class="text-text">{{ $device->name }}</strong> akan dihapus permanen.
                                                                Riwayat data bacaan tetap tersimpan, tetapi perangkat tidak dapat mengirim data lagi.
                                                            </p>
                                                        </div>
                                                    </div>

                                                    <div class="mt-5 flex items-center justify-end gap-2">
                                                        <button type="button" @click="confirmOpen = false"
                                                                class="px-3 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition">
                                                            Batal
                                                        </button>
                                                        <form method="POST" action="{{ route('web.admin.devices.destroy', $device) }}">
                                                            @csrf
                                                            @method('DELETE')
                                                            <button type="submit"
                                                                    class="px-3 py-2 rounded-xl text-xs font-semibold text-danger bg-danger-bg border border-danger hover:opacity-90 transition">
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
