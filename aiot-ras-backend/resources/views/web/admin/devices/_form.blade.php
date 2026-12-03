@php($isEdit = $device !== null)

<div class="max-w-2xl">
    <div class="mb-5">
        <h2 class="text-xl font-semibold text-text">{{ $isEdit ? 'Ubah perangkat' : 'Tambah perangkat' }}</h2>
        <p class="text-xs text-muted mt-0.5">
            {{ $isEdit
                ? 'Perbarui nama, kolam, atau status perangkat. Kunci API hanya berubah lewat tombol putar kunci.'
                : 'Lengkapi data perangkat baru. Kunci API dibuat otomatis dan hanya ditampilkan satu kali.' }}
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
            <legend class="px-1 text-sm font-semibold text-text">Data perangkat</legend>
        <div>
            <label for="name" class="block text-sm font-medium text-text mb-1">
                Nama perangkat <span class="text-danger">*</span>
            </label>
            <input id="name" name="name" type="text" required maxlength="255"
                   value="{{ old('name', $device?->name) }}"
                   @if($errors->has('name')) aria-invalid="true" @endif
                   placeholder="Contoh: Node Sensor 01"
                   class="w-full min-h-11 rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none focus:ring-2 focus:ring-primary {{ $errors->has('name') ? 'border-danger' : 'border-border focus:border-primary' }}">
            @error('name')
                <p class="mt-1 text-sm text-danger">{{ $message }}</p>
            @enderror
        </div>

        <div>
            <label for="pond_id" class="block text-sm font-medium text-text mb-1">
                Kolam <span class="text-danger">*</span>
            </label>
            <select id="pond_id" name="pond_id" required
                    @if($errors->has('pond_id')) aria-invalid="true" @endif
                    class="w-full min-h-11 rounded-xl border px-3 py-2 text-sm bg-surface text-text focus:outline-none focus:ring-2 focus:ring-primary {{ $errors->has('pond_id') ? 'border-danger' : 'border-border focus:border-primary' }}">
                <option value="">Pilih kolam</option>
                @foreach($ponds as $pond)
                    <option value="{{ $pond->id }}" @selected((int) old('pond_id', $device?->pond_id) === $pond->id)>{{ $pond->name }}</option>
                @endforeach
            </select>
            @error('pond_id')
                <p class="mt-1 text-sm text-danger">{{ $message }}</p>
            @enderror
        </div>
        </fieldset>

        <fieldset class="rounded-xl border border-border p-4">
            <legend class="px-1 text-sm font-semibold text-text">Status</legend>
            <div>
            <label class="inline-flex min-h-11 items-center gap-2.5 cursor-pointer">
                <input type="hidden" name="is_active" value="0">
                <input id="is_active" name="is_active" type="checkbox" value="1"
                       @if($errors->has('is_active')) aria-invalid="true" @endif
                       @checked(old('is_active', $device?->is_active ?? true))
                       class="w-4 h-4 rounded border-border text-primary focus:ring-primary">
                <span class="text-sm font-medium text-text">Perangkat aktif</span>
            </label>
            <p class="mt-1 text-sm text-muted">
                Perangkat nonaktif tetap tersimpan, tetapi kuncinya tidak dapat dipakai untuk mengirim data.
            </p>
            @error('is_active')
                <p class="mt-1 text-sm text-danger">{{ $message }}</p>
            @enderror
            </div>
        </fieldset>

        @unless($isEdit)
            <div class="p-3 rounded-xl bg-surface-alt border border-border text-sm text-muted">
                Kunci API akan dibuat otomatis setelah perangkat disimpan dan hanya ditampilkan satu kali.
                Simpan kunci tersebut untuk dipasang pada perangkat.
            </div>
        @endunless

        <div class="pt-2 flex items-center gap-2">
            <button type="submit"
                    class="inline-flex min-h-11 items-center gap-2 px-4 py-2 rounded-xl text-xs font-semibold text-primary-contrast bg-primary hover:bg-primary/90 transition-colors duration-150">
                <x-icon name="check-circle" size="w-4 h-4" />
                Simpan
            </button>
            <a href="{{ route('web.admin.devices') }}"
               class="inline-flex min-h-11 items-center px-4 py-2 rounded-xl text-xs font-semibold text-muted bg-surface-alt border border-border hover:text-text transition-colors duration-150">
                Batal
            </a>
        </div>
    </form>
</div>
