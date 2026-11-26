<?php

namespace Tests\Feature\Web;

use App\Models\Pond;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class HistoryWebTest extends TestCase
{
    use RefreshDatabase;

    public function test_petugas_can_access_history_page(): void
    {
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($user)->get('/history')->assertStatus(200);
    }

    public function test_admin_can_access_history_page(): void
    {
        $admin = User::factory()->admin()->create();

        $this->actingAs($admin)->get('/history')->assertStatus(200);
    }

    public function test_history_page_shows_pond_selector(): void
    {
        Pond::factory()->create(['name' => 'Kolam A']);
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $response = $this->actingAs($user)->get('/history');

        $response->assertStatus(200);
        $response->assertSee('Kolam A');
    }

    public function test_history_with_pond_and_parameter_filter_shows_data(): void
    {
        $pond = Pond::factory()->create(['name' => 'Kolam Test']);
        $user = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $response = $this->actingAs($user)->get("/history?pond_id={$pond->id}&parameter=ph");

        $response->assertStatus(200);
    }

    public function test_guest_is_redirected_from_history(): void
    {
        $this->get('/history')->assertRedirect('/login');
    }
}
