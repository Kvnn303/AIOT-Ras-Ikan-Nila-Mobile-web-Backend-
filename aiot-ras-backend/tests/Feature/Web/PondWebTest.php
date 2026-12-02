<?php

namespace Tests\Feature\Web;

use App\Models\Pond;
use App\Models\SensorReading;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PondWebTest extends TestCase
{
    use RefreshDatabase;

    private function petugas(): User
    {
        return User::factory()->create(['role' => User::ROLE_PETUGAS]);
    }

    // ----------------------------------------------------------------
    // Daftar kolam
    // ----------------------------------------------------------------

    public function test_petugas_can_access_pond_list(): void
    {
        $response = $this->actingAs($this->petugas())->get('/ponds');
        $response->assertStatus(200);
    }

    public function test_pond_list_shows_pond_names(): void
    {
        Pond::factory()->create(['name' => 'Kolam A']);
        Pond::factory()->create(['name' => 'Kolam B']);

        $response = $this->actingAs($this->petugas())->get('/ponds');

        $response->assertStatus(200);
        $response->assertSee('Kolam A');
        $response->assertSee('Kolam B');
    }

    // ----------------------------------------------------------------
    // Detail kolam – dengan data
    // ----------------------------------------------------------------

    public function test_petugas_can_access_pond_detail(): void
    {
        $pond = Pond::factory()->create();

        $response = $this->actingAs($this->petugas())->get("/ponds/{$pond->id}");
        $response->assertStatus(200);
    }

    public function test_pond_detail_shows_pond_name(): void
    {
        $pond = Pond::factory()->create(['name' => 'Kolam Uji Coba']);

        $response = $this->actingAs($this->petugas())->get("/ponds/{$pond->id}");

        $response->assertStatus(200);
        $response->assertSee('Kolam Uji Coba');
    }

    // ----------------------------------------------------------------
    // Detail kolam – TANPA data sensor (harus empty-state, bukan error)
    // ----------------------------------------------------------------

    public function test_pond_detail_without_sensor_data_shows_empty_state(): void
    {
        $pond = Pond::factory()->create(['name' => 'Kolam Kosong']);

        $response = $this->actingAs($this->petugas())->get("/ponds/{$pond->id}");

        $response->assertStatus(200);
        $response->assertSee('Belum ada data', false);
    }

    // ----------------------------------------------------------------
    // Detail kolam – dengan data sensor
    // ----------------------------------------------------------------

    public function test_pond_detail_shows_parameters_when_reading_exists(): void
    {
        $pond = Pond::factory()->create();
        SensorReading::factory()->create([
            'pond_id' => $pond->id,
            'ph' => 7.5,
            'temperature' => 28.0,
            'recorded_at' => now(),
        ]);

        $response = $this->actingAs($this->petugas())->get("/ponds/{$pond->id}");

        $response->assertStatus(200);
        $response->assertSee('pH', false);
        $response->assertSee('Suhu', false);
    }

    public function test_pond_detail_keeps_layered_header_and_accessible_stacked_chart_table(): void
    {
        $pond = Pond::factory()->create(['name' => 'Kolam Operasional', 'location' => 'Sisi timur']);

        $response = $this->actingAs($this->petugas())->get("/ponds/{$pond->id}");

        $response->assertOk();
        $response->assertSee('Kolam Operasional');
        $response->assertSee('Lokasi: Sisi timur');
        $response->assertSee('Perangkat:');
        $response->assertSee('Grafik Riwayat Parameter');
        $response->assertSee('pondChartAriaLive', false);
        $response->assertSee('table-stack', false);
        $response->assertSee('Status', false);
    }

    // ----------------------------------------------------------------
    // Chart data endpoint
    // ----------------------------------------------------------------

    public function test_chart_data_endpoint_returns_json(): void
    {
        $pond = Pond::factory()->create();

        $response = $this->actingAs($this->petugas())
            ->getJson("/api/v1/ponds/{$pond->id}/readings/series?parameter=ph&bucket=hour");

        $response->assertStatus(200);
        $response->assertJsonStructure(['pond_id', 'parameter', 'bucket', 'data']);
    }

    public function test_chart_data_returns_empty_array_for_pond_without_data(): void
    {
        $pond = Pond::factory()->create();

        $response = $this->actingAs($this->petugas())
            ->getJson("/api/v1/ponds/{$pond->id}/readings/series?parameter=ph&bucket=hour");

        $response->assertStatus(200);
        $response->assertJsonPath('data', []);
    }

    // ----------------------------------------------------------------
    // Rute admin – 404 untuk kolam tidak ditemukan
    // ----------------------------------------------------------------

    public function test_pond_detail_returns_404_for_nonexistent_pond(): void
    {
        $response = $this->actingAs($this->petugas())->get('/ponds/99999');
        $response->assertStatus(404);
    }
}
