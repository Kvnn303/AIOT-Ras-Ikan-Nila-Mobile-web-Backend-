<?php

namespace Tests\Feature\Web;

use App\Models\Alert;
use App\Models\Device;
use App\Models\Pond;
use App\Models\SensorReading;
use App\Models\Threshold;
use App\Models\User;
use App\Support\SensorParameter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use Tests\TestCase;

/**
 * Daftar periksa mutu tampilan DESIGN.md bagian 12 (permukaan web).
 */
class DesignChecklistTest extends TestCase
{
    use RefreshDatabase;

    private User $petugas;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        $this->petugas = User::factory()->create(['role' => User::ROLE_PETUGAS]);
        $this->admin = User::factory()->admin()->create();
    }

    private function makeDevice(Pond $pond, ?string $lastSeenAt = null): Device
    {
        return Device::create([
            'pond_id' => $pond->id,
            'name' => 'Node '.$pond->id,
            'api_key_hash' => hash('sha256', Str::random(64)),
            'is_active' => true,
            'last_seen_at' => $lastSeenAt,
        ]);
    }

    private function makeReading(Pond $pond, array $values, ?string $recordedAt = null): SensorReading
    {
        return SensorReading::factory()->create(array_merge([
            'pond_id' => $pond->id,
            'recorded_at' => $recordedAt ?? now(),
        ], $values));
    }

    private function phThreshold(float $normalMin = 6.5, float $normalMax = 8.5): Threshold
    {
        return Threshold::create([
            'parameter' => 'ph',
            'normal_min' => $normalMin,
            'normal_max' => $normalMax,
            'danger_min' => 5.0,
            'danger_max' => 10.0,
        ]);
    }

    // ----------------------------------------------------------------
    // Butir 1: enam nilai parameter tampil di Beranda/Dasbor
    // ----------------------------------------------------------------

    public function test_dashboard_shows_six_parameter_values_for_each_pond(): void
    {
        $pond = Pond::factory()->create(['name' => 'Kolam Enam Parameter']);
        $this->makeDevice($pond, now()->toDateTimeString());
        $this->makeReading($pond, [
            'ph' => 7.2,
            'temperature' => 28.0,
            'ammonia' => 0.12,
            'turbidity' => 5.0,
            'water_level' => 80.0,
            'dissolved_oxygen' => 6.5,
        ]);

        $response = $this->actingAs($this->petugas)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertSee('pH');
        $response->assertSee('Suhu');
        $response->assertSee('Amonia');
        $response->assertSee('Kekeruhan');
        $response->assertSee('Oksigen Terlarut (DO)');
        $response->assertSee('Level Air');

        $response->assertSee('7,2');
        $response->assertSee('28');
        $response->assertSee('0,12');
        $response->assertSee('5');
        $response->assertSee('80');
        $response->assertSee('6,5');
    }

    /**
     * Butir 12 + DESIGN.md 4, 6.3, 6.4: setiap parameter punya wadah ikon
     * tonal (primary-tint) di ubin dasbor dan kartu parameter detail.
     */
    public function test_each_parameter_tile_and_detail_card_has_a_primary_tint_icon(): void
    {
        $pond = Pond::factory()->create(['name' => 'Kolam Ikon Parameter']);
        $this->makeDevice($pond, now()->toDateTimeString());
        $this->makeReading($pond, [
            'ph' => 7.2,
            'temperature' => 28.0,
            'ammonia' => 0.12,
            'turbidity' => 5.0,
            'water_level' => 80.0,
            'dissolved_oxygen' => 6.5,
        ]);
        $this->phThreshold();

        $dashboard = (string) $this->actingAs($this->petugas)->get('/dashboard')->getContent();
        $detail = (string) $this->actingAs($this->petugas)->get('/ponds/'.$pond->id)->getContent();

        $this->assertSame(6, substr_count($dashboard, 'data-parameter-icon='), 'Dasbor harus memuat 6 ikon ubin parameter');
        $this->assertSame(6, substr_count($detail, 'data-parameter-icon='), 'Detail kolam harus memuat 6 ikon kartu parameter');
        $this->assertStringContainsString('Oksigen (DO)', $dashboard);

        foreach (SensorParameter::all() as $parameter) {
            $tile = $this->iconTag($dashboard, $parameter);
            $this->assertStringContainsString('bg-primary-tint', $tile, 'Ubin '.$parameter.' harus berlatar primary-tint');
            $this->assertStringContainsString('w-7 h-7', $tile, 'Wadah ikon ubin harus 28 px');
            $this->assertStringContainsString('text-primary', $tile, 'Ikon ubin harus berwarna primary');

            $card = $this->iconTag($detail, $parameter);
            $this->assertStringContainsString('bg-primary-tint', $card, 'Kartu '.$parameter.' harus berlatar primary-tint');
            $this->assertStringContainsString('w-9 h-9', $card, 'Wadah ikon kartu harus 36 px');
            $this->assertStringContainsString('text-primary', $card, 'Ikon kartu harus berwarna primary');
        }
    }

    private function iconTag(string $html, string $parameter): string
    {
        $pattern = '/<span\b[^>]*data-parameter-icon="'.preg_quote($parameter, '/').'"[^>]*>/';
        $this->assertSame(1, preg_match($pattern, $html, $matches), 'Ikon parameter '.$parameter.' tidak ditemukan');

        return $matches[0];
    }

    // ----------------------------------------------------------------
    // Butir 2: jumlah kartu ringkasan = total kolam, Offline bukan Normal
    // ----------------------------------------------------------------

    public function test_summary_counts_sum_to_total_and_offline_is_not_normal(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-18 02:00:00'));

        // Normal: ada pembacaan, perangkat online.
        $normal = Pond::factory()->create(['name' => 'Kolam Normal']);
        $this->makeDevice($normal, '2026-11-18 01:59:00');
        $this->makeReading($normal, ['ph' => 7.2]);

        // Offline: ada pembacaan, perangkat lama tidak mengirim.
        $offline = Pond::factory()->create(['name' => 'Kolam Offline']);
        $this->makeDevice($offline, '2026-11-18 00:00:00');
        $this->makeReading($offline, ['ph' => 7.2], '2026-11-18 01:30:00');

        // Belum ada data: tidak pernah ada pembacaan.
        Pond::factory()->create(['name' => 'Kolam Baru']);

        $response = $this->actingAs($this->petugas)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertViewHas('summary', function (array $summary): bool {
            $sum = $summary['normal'] + $summary['warning'] + $summary['danger']
                + $summary['offline'] + $summary['no_data'];

            return $summary['total'] === 3
                && $summary['normal'] === 1
                && $summary['offline'] === 1
                && $summary['no_data'] === 1
                && $summary['warning'] === 0
                && $summary['danger'] === 0
                && $sum === $summary['total'];
        });

        $response->assertSee('Belum ada data');
        $response->assertSee('Offline');
    }

    // ----------------------------------------------------------------
    // Butir 3: data lama berlabel "Data terakhir" dan waktu WIB
    // ----------------------------------------------------------------

    public function test_offline_pond_card_labels_last_data_in_wib(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-18 02:00:00')); // 09.00 WIB

        $pond = Pond::factory()->create();
        $this->makeDevice($pond, '2026-11-18 00:00:00');
        $this->makeReading($pond, ['ph' => 7.2], '2026-11-18 01:33:00'); // 08.33 WIB

        $response = $this->actingAs($this->petugas)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertSee('Data terakhir 08:33');
        $response->assertDontSee('01:33');
    }

    public function test_online_pond_card_shows_updated_time_in_wib(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-18 02:00:00')); // 09.00 WIB

        $pond = Pond::factory()->create();
        $this->makeDevice($pond, '2026-11-18 01:59:00');
        $this->makeReading($pond, ['ph' => 7.2], '2026-11-18 01:33:00'); // 08.33 WIB

        $response = $this->actingAs($this->petugas)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertSee('Diperbarui 08:33');
        $response->assertSee('27 menit lalu');
    }

    public function test_admin_device_table_uses_wib_not_utc(): void
    {
        $pond = Pond::factory()->create();
        $this->makeDevice($pond, '2026-11-18 01:33:00');

        $response = $this->actingAs($this->admin)->get('/admin/devices');

        $response->assertStatus(200);
        $response->assertSee('08:33');
        $response->assertDontSee('01:33');
    }

    // ----------------------------------------------------------------
    // Butir 4: setiap status = ikon + kata
    // ----------------------------------------------------------------

    public function test_every_status_chip_renders_an_icon_and_a_word(): void
    {
        $statuses = [
            'normal' => 'Normal',
            'warning' => 'Waspada',
            'danger' => 'Bahaya',
            'offline' => 'Offline',
            'no_data' => 'Belum ada data',
        ];

        foreach ($statuses as $status => $label) {
            $this->blade('<x-status-chip :status="$status" />', ['status' => $status])
                ->assertSee($label)
                ->assertSee('<svg', false);
        }
    }

    public function test_pond_detail_status_chip_reflects_danger_not_always_normal(): void
    {
        $this->phThreshold();
        $pond = Pond::factory()->create();
        $this->makeDevice($pond, now()->toDateTimeString());
        $this->makeReading($pond, ['ph' => 4.5]);

        $response = $this->actingAs($this->petugas)->get("/ponds/{$pond->id}");

        $response->assertStatus(200);
        $response->assertSee('Bahaya');
    }

    // ----------------------------------------------------------------
    // Butir 5: rentang normal dari tabel thresholds
    // ----------------------------------------------------------------

    public function test_normal_range_text_comes_from_thresholds(): void
    {
        $this->phThreshold(6.5, 8.5);
        $pond = Pond::factory()->create();
        $this->makeDevice($pond, now()->toDateTimeString());
        $this->makeReading($pond, ['ph' => 7.2]);

        $this->actingAs($this->petugas)->get("/ponds/{$pond->id}")
            ->assertStatus(200)
            ->assertSee('Normal 6,5 sampai 8,5');

        Threshold::where('parameter', 'ph')->update([
            'normal_min' => 6.0,
            'normal_max' => 8.0,
        ]);

        $this->actingAs($this->petugas)->get("/ponds/{$pond->id}")
            ->assertStatus(200)
            ->assertSee('Normal 6 sampai 8')
            ->assertDontSee('Normal 6,5 sampai 8,5');
    }

    // ----------------------------------------------------------------
    // Butir 6: token terang/gelap sesuai DESIGN.md bagian 2 dan kontras
    // ----------------------------------------------------------------

    public function test_app_css_uses_design_dark_tokens_and_accessible_offline_tokens(): void
    {
        $css = (string) file_get_contents(resource_path('css/app.css'));

        $required = [
            '#1C4045', // primary-tint gelap
            '#123D2A', '#8FE3B4', // normal gelap
            '#4A3600', '#F6CB72', // warning gelap
            '#4D1B18', '#FFB4AB', // danger gelap
            '#263438', '#B8C7CA', // offline gelap
            '#E7EDEE', '#44575B', // offline terang (offline-on, bukan #5F6F73)
        ];

        foreach ($required as $hex) {
            $this->assertStringContainsStringIgnoringCase($hex, $css, "app.css harus memuat token {$hex}");
        }

        $this->assertStringNotContainsStringIgnoringCase(
            '--offline-on: #5F6F73',
            $css,
            'offline-on terang harus #44575B agar kontras teks di atas offline-bg memenuhi 4.5:1'
        );
    }

    // ----------------------------------------------------------------
    // Butir 9: tidak ada hex di luar token
    // ----------------------------------------------------------------

    public function test_views_do_not_hardcode_colors(): void
    {
        $files = new \RecursiveIteratorIterator(
            new \RecursiveDirectoryIterator(resource_path('views'))
        );

        $offenders = [];

        foreach ($files as $file) {
            if (! $file->isFile() || ! str_ends_with($file->getFilename(), '.blade.php')) {
                continue;
            }

            $contents = (string) file_get_contents($file->getPathname());

            if (preg_match('/#[0-9a-fA-F]{3,8}\b/', $contents)) {
                $offenders[] = str_replace(resource_path('views').DIRECTORY_SEPARATOR, '', $file->getPathname());
            }
        }

        $scripts = new \RecursiveIteratorIterator(
            new \RecursiveDirectoryIterator(resource_path('js'))
        );

        foreach ($scripts as $file) {
            if (! $file->isFile() || ! str_ends_with($file->getFilename(), '.js')) {
                continue;
            }

            $contents = (string) file_get_contents($file->getPathname());

            if (preg_match('/#[0-9a-fA-F]{3,8}\b/', $contents)) {
                $offenders[] = str_replace(resource_path('js').DIRECTORY_SEPARATOR, '', $file->getPathname());
            }
        }

        $this->assertSame([], $offenders, 'Berkas tampilan tidak boleh memuat hex: '.implode(', ', $offenders));
    }

    // ----------------------------------------------------------------
    // Butir 8 & 10: grafik 0/1/banyak titik, ringkasan, tabel, aksesibilitas
    // ----------------------------------------------------------------

    public function test_chart_panel_has_zero_one_many_states_summary_and_accessible_table(): void
    {
        $pond = Pond::factory()->create();

        $response = $this->actingAs($this->petugas)->get("/ponds/{$pond->id}");

        $response->assertStatus(200);
        $response->assertSee('Belum ada data pada rentang ini');
        $response->assertSee('Baru satu titik data pada rentang ini');
        $response->assertSee('Nilai terkini');
        $response->assertSee('Rata-rata');
        $response->assertSee('Maks');
        $response->assertSee('Reset zoom');
        $response->assertSee('Tabel');
        $response->assertSee('id="pondChartAriaLive"', false);
    }

    public function test_chart_data_marks_each_point_with_threshold_status(): void
    {
        $this->phThreshold(6.5, 8.5);
        $pond = Pond::factory()->create();
        $this->makeReading($pond, ['ph' => 4.5]);

        $response = $this->actingAs($this->petugas)
            ->getJson("/api/v1/ponds/{$pond->id}/readings/series?parameter=ph&bucket=hour");

        $response->assertStatus(200);
        $response->assertJsonPath('data.0.status', 'danger');
    }

    // ----------------------------------------------------------------
    // Butir 11: lonceng + lencana + toast + polling (web)
    // ----------------------------------------------------------------

    public function test_alert_recent_endpoint_returns_unread_count_and_wib_time(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-18 02:00:00'));

        $pond = Pond::factory()->create(['name' => 'Kolam Lonceng']);
        Alert::factory()->create([
            'pond_id' => $pond->id,
            'level' => Alert::LEVEL_DANGER,
            'message' => 'pH terlalu rendah (4.50)',
            'triggered_at' => '2026-11-18 01:33:00',
        ]);
        Alert::factory()->create([
            'pond_id' => $pond->id,
            'level' => Alert::LEVEL_WARNING,
            'message' => 'Suhu terlalu tinggi (36.20)',
            'triggered_at' => '2026-11-18 01:40:00',
            'read_at' => '2026-11-18 01:45:00',
        ]);

        $response = $this->actingAs($this->petugas)->getJson('/api/v1/alerts/recent');

        $response->assertStatus(200);
        $response->assertJsonPath('unread_count', 1);
        $response->assertJsonPath('worst_level', 'danger');
        $response->assertJsonPath('alerts.0.time', '08:33');
        $response->assertJsonPath('alerts.0.message', 'pH terlalu rendah (4.50)');
    }

    public function test_layout_renders_notification_bell_dropdown_and_toast_container(): void
    {
        $response = $this->actingAs($this->petugas)->get('/dashboard');

        $response->assertStatus(200);
        $response->assertSee('Peringatan Belum Dibaca');
        $response->assertSee('Lihat semua peringatan');
        $response->assertSee('/api/v1/alerts/recent', false);
        $response->assertSee('Lihat kolam');
        $response->assertSee('aria-live="polite"', false);
    }

    // ----------------------------------------------------------------
    // Butir 7: lebar 360 px tanpa gulir horizontal
    // ----------------------------------------------------------------

    public function test_admin_and_history_tables_use_stacked_layout_instead_of_horizontal_scroll(): void
    {
        $pond = Pond::factory()->create();
        $this->makeDevice($pond, now()->toDateTimeString());
        $this->phThreshold();
        $this->makeReading($pond, ['ph' => 7.2], '2026-11-18 01:33:00');

        $pages = [
            '/admin/ponds',
            '/admin/devices',
            '/admin/users',
            '/history?pond_id='.$pond->id.'&parameter=ph',
        ];

        foreach ($pages as $page) {
            $response = $this->actingAs($this->admin)->get($page);

            $response->assertStatus(200);
            $response->assertSee('table-stack');
            // Gulir di dalam kartu hanya sebagai cadangan saat teks diperbesar;
            // di bawah 640 px tabel berubah menjadi kartu bertumpuk (lihat app.css).
            $response->assertSee('overflow-x-auto');
        }

        $css = file_get_contents(resource_path('css/app.css'));
        $this->assertStringContainsString('@media (max-width: 639px)', $css);
        $this->assertStringContainsString('.table-stack td[data-label]::before', $css);
    }

    public function test_threshold_page_uses_card_layout_with_visible_field_labels(): void
    {
        $this->phThreshold();

        $response = $this->actingAs($this->admin)->get('/admin/thresholds');

        $response->assertStatus(200);
        $response->assertSee('Batas Bawah Bahaya');
        $response->assertSee('Batas Atas Bahaya');
        $response->assertSee('threshold-form-ph', false);
        // Tata letak kartu, bukan tabel enam kolom yang memotong tombol Simpan.
        $response->assertDontSee('table-fixed');
    }

    public function test_history_table_uses_wib_and_comma_decimals(): void
    {
        Carbon::setTestNow(Carbon::parse('2026-11-18 02:00:00'));

        $pond = Pond::factory()->create();
        $this->makeReading($pond, ['ph' => 7.2], '2026-11-18 01:33:00');

        $response = $this->actingAs($this->petugas)
            ->get('/history?pond_id='.$pond->id.'&parameter=ph');

        $response->assertStatus(200);
        $response->assertSee('08:33 WIB');
        $response->assertSee('7,2');
        $response->assertDontSee('01:33');
    }

    public function test_chart_module_localizes_values_and_respects_reduced_motion(): void
    {
        $chartModule = file_get_contents(resource_path('js/chart-module.js'));

        $this->assertStringContainsString("Intl.NumberFormat('id-ID'", $chartModule);
        $this->assertStringContainsString("matchMedia('(prefers-reduced-motion: reduce)')", $chartModule);
        $this->assertStringContainsString('animation: reduceMotion ? false', $chartModule);
        $this->assertStringContainsString('size: 12', $chartModule);
        $this->assertStringNotContainsString('.toFixed(', $chartModule);
    }
}
