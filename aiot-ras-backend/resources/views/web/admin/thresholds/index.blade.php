<x-layouts.app title="Ambang Batas">
    <x-slot:header>
        Ambang Batas Global
    </x-slot:header>

    <div class="mb-6">
        <h2 class="text-xl font-bold text-text">Ambang Batas Parameter</h2>
        <p class="text-xs text-muted mt-0.5">
            Konfigurasi global untuk seluruh kolam. Hanya parameter yang sudah ada di tabel ambang batas yang dapat diubah.
        </p>
    </div>

    <div class="mb-5 p-4 rounded-2xl bg-surface-alt border border-border text-xs text-muted space-y-1.5">
        <p class="font-semibold text-text">Aturan urutan ambang batas</p>
        <p>
            Nilai harus memenuhi
            <span class="font-tabular font-semibold text-text">danger_min &le; normal_min &le; normal_max &le; danger_max</span>.
            Kolom kosong berarti tidak ada batas pada sisi tersebut.
        </p>
        <p>
            Status <span class="font-semibold text-warning">Waspada</span> muncul saat nilai melewati batas normal,
            status <span class="font-semibold text-danger">Bahaya</span> saat nilai melewati batas bahaya.
            Perubahan hanya berlaku untuk evaluasi data baru; data bacaan lama tidak diubah.
        </p>
    </div>

    @if($errors->any())
        <div class="mb-5 p-4 rounded-2xl bg-danger-bg border border-danger/30 text-danger-on text-sm" role="alert">
            <div class="flex items-center gap-2 font-semibold">
                <x-icon name="alert-triangle" size="w-4 h-4" class="text-danger" />
                <span>Periksa kembali nilai ambang batas</span>
            </div>
            <ul class="mt-2 list-disc list-inside space-y-1 text-xs">
                @foreach($errors->all() as $error)
                    <li>{{ $error }}</li>
                @endforeach
            </ul>
        </div>
    @endif

    @if($thresholds->isEmpty())
        <x-empty-state title="Belum Ada Ambang Batas"
                       description="Tabel thresholds belum memiliki data. Parameter tidak ditambahkan otomatis dari halaman ini."
                       icon="settings" />
    @else
        <div class="space-y-3">
            @foreach($parameters as $parameter)
                @php($threshold = $thresholds->get($parameter))
                @php($isSubmitted = old('parameter') === $parameter)

                <div class="bg-surface border border-border rounded-2xl p-4 sm:p-5 shadow-2xs">
                    <div class="flex items-center gap-2.5 mb-3">
                        <span class="w-9 h-9 rounded-xl bg-primary-tint text-primary flex items-center justify-center shrink-0">
                            <x-icon :name="\App\Support\SensorParameter::icon($parameter)" size="w-4 h-4" />
                        </span>
                        <div class="min-w-0">
                            <p class="font-semibold text-text">{{ \App\Support\SensorParameter::label($parameter) }}</p>
                            <p class="text-xs text-muted">{{ \App\Support\SensorParameter::unit($parameter) }}</p>
                        </div>
                    </div>

                    @if($threshold)
                        <form id="threshold-form-{{ $parameter }}"
                              method="POST"
                              action="{{ route('web.admin.thresholds.update', $parameter) }}">
                            @csrf
                            @method('PATCH')
                            <input type="hidden" name="parameter" value="{{ $parameter }}">

                            <div class="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-3">
                                @foreach(['danger_min' => 'Batas Bawah Bahaya', 'normal_min' => 'Batas Bawah Normal', 'normal_max' => 'Batas Atas Normal', 'danger_max' => 'Batas Atas Bahaya'] as $field => $fieldLabel)
                                    <div class="min-w-0">
                                        <label for="{{ $field }}-{{ $parameter }}"
                                               class="block text-[11px] font-semibold uppercase tracking-wider text-muted mb-1">
                                            {{ $fieldLabel }}
                                        </label>
                                        <input id="{{ $field }}-{{ $parameter }}"
                                               name="{{ $field }}"
                                               type="number" step="0.001"
                                               value="{{ $isSubmitted ? old($field) : $threshold->{$field} }}"
                                               placeholder="Tidak dibatasi"
                                               class="w-full min-w-0 rounded-xl border px-3 py-2 text-sm font-tabular bg-surface text-text focus:outline-none {{ $isSubmitted && $errors->has($field) ? 'border-danger' : 'border-border focus:border-primary' }}">
                                        @if($isSubmitted)
                                            @error($field)
                                                <p class="mt-1 text-[11px] text-danger">{{ $message }}</p>
                                            @enderror
                                        @endif
                                    </div>
                                @endforeach
                            </div>

                            @if($isSubmitted)
                                @error('thresholds')
                                    <p class="mt-2 text-[11px] text-danger">{{ $message }}</p>
                                @enderror
                            @endif

                            <div class="mt-3 flex justify-end">
                                <button type="submit"
                                        class="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition">
                                    <x-icon name="check-circle" size="w-3.5 h-3.5" />
                                    Simpan
                                </button>
                            </div>
                        </form>
                    @else
                        <p class="text-xs text-muted">
                            Belum dikonfigurasi. Parameter tidak ditambahkan otomatis dari halaman ini.
                        </p>
                    @endif
                </div>
            @endforeach
        </div>
    @endif
</x-layouts.app>
