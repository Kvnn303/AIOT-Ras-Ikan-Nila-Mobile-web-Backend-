<?php

namespace Tests\Feature\Web;

use App\Models\Alert;
use App\Models\Device;
use App\Models\Pond;
use App\Models\Threshold;
use App\Models\User;
use App\Support\SensorParameter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class InteractionMarkupTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_create_and_edit_forms_expose_shared_interaction_hooks(): void
    {
        $admin = User::factory()->admin()->create();
        $pond = Pond::factory()->create();
        $device = Device::create([
            'pond_id' => $pond->id,
            'name' => 'Node Audit',
            'api_key_hash' => hash('sha256', Str::random(64)),
            'is_active' => true,
        ]);
        $managedUser = User::factory()->create(['role' => User::ROLE_PETUGAS]);
        Threshold::create([
            'parameter' => SensorParameter::PH,
            'normal_min' => 6.5,
            'normal_max' => 8.5,
            'danger_min' => 6.0,
            'danger_max' => 9.0,
        ]);

        $this->actingAs($admin)->get('/admin/ponds/create')->assertOk()
            ->assertSee('data-submit-feedback', false)
            ->assertSee('data-unsaved-form', false);

        $this->actingAs($admin)->get('/admin/devices/create')->assertOk()
            ->assertSee('data-submit-feedback', false)
            ->assertSee('data-unsaved-form', false);

        $this->actingAs($admin)->get('/admin/users/create')->assertOk()
            ->assertSee('data-submit-feedback', false)
            ->assertSee('data-unsaved-form', false);

        $this->actingAs($admin)->get("/admin/users/{$managedUser->id}/edit")->assertOk()
            ->assertSee('data-submit-feedback', false)
            ->assertSee('data-unsaved-form', false);

        $this->actingAs($admin)->get('/admin/thresholds')->assertOk()
            ->assertSee('data-submit-feedback', false)
            ->assertSee('data-unsaved-form', false)
            ->assertSee('threshold-form-ph', false);

        $this->assertNotNull($device->id);
    }

    public function test_admin_action_forms_have_shared_submit_feedback_hook(): void
    {
        $admin = User::factory()->admin()->create();
        $pond = Pond::factory()->create();
        $device = Device::create([
            'pond_id' => $pond->id,
            'name' => 'Node Audit',
            'api_key_hash' => hash('sha256', Str::random(64)),
            'is_active' => true,
        ]);
        $managedUser = User::factory()->create(['role' => User::ROLE_PETUGAS]);

        $this->actingAs($admin)->get('/admin/ponds')->assertOk()
            ->assertSee('data-submit-feedback', false);

        $this->actingAs($admin)->get('/admin/devices')->assertOk()
            ->assertSee('data-submit-feedback', false);

        $this->actingAs($admin)->get('/admin/users')->assertOk()
            ->assertSee('data-submit-feedback', false);

        $this->assertNotNull($device->id);
        $this->assertNotNull($managedUser->id);
    }

    public function test_monitoring_mark_read_form_and_flash_toasts_use_shared_hooks(): void
    {
        $admin = User::factory()->admin()->create();
        Alert::factory()->create();

        $this->actingAs($admin)->get('/alerts')->assertOk()
            ->assertSee('data-submit-feedback', false)
            ->assertSee('aria-busy="false"', false)
            ->assertSee('Tandai Dibaca');

        $this->actingAs($admin)->withSession(['success' => 'Data tersimpan.'])->get('/dashboard')
            ->assertOk()
            ->assertSee('data-flash-toast', false)
            ->assertSee('role="status"', false)
            ->assertSee('Data tersimpan.');

        $this->actingAs($admin)->withSession(['error' => 'Gagal menyimpan.'])->get('/dashboard')
            ->assertOk()
            ->assertSee('data-flash-toast', false)
            ->assertSee('role="alert"', false)
            ->assertSee('Gagal menyimpan.');
    }

    public function test_device_key_copy_hook_is_rendered_with_live_region(): void
    {
        $admin = User::factory()->admin()->create();

        $this->actingAs($admin)
            ->withSession([
                'device_api_key' => 'kunci-uji-tampil-sekali',
                'device_api_key_name' => 'Node Audit',
            ])
            ->get('/admin/devices')->assertOk()
            ->assertSee('data-device-key-copy', false)
            ->assertSee('aria-live="polite"', false)
            ->assertSee('Tersalin')
            ->assertSee('kunci-uji-tampil-sekali');
    }
}
