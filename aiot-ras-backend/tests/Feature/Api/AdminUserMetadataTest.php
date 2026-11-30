<?php

namespace Tests\Feature\Api;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminUserMetadataTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_user_list_and_show_include_google_login_metadata_without_google_id(): void
    {
        $admin = User::factory()->admin()->create();
        $linkedUser = User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'google_id' => 'linked-subject-fixture',
            'last_login_at' => '2026-11-18 01:30:00',
            'last_login_method' => 'google',
        ]);

        $list = $this->actingAs($admin)->getJson('/api/v1/users');
        $list->assertOk()->assertJsonPath('data.0.google_linked', true);
        $listed = collect($list->json('data'))->firstWhere('id', $linkedUser->id);
        $this->assertTrue($listed['google_linked']);
        $this->assertSame('google', $listed['last_login_method']);
        $this->assertSame('2026-11-18T01:30:00Z', $listed['last_login_at']);
        $this->assertArrayNotHasKey('google_id', $listed);
        $this->assertStringNotContainsString('linked-subject-fixture', $list->getContent());

        $show = $this->getJson('/api/v1/users/'.$linkedUser->id);
        $show->assertOk()
            ->assertJsonPath('data.google_linked', true)
            ->assertJsonPath('data.last_login_method', 'google')
            ->assertJsonPath('data.last_login_at', '2026-11-18T01:30:00Z')
            ->assertJsonMissingPath('data.google_id');
    }

    public function test_user_without_login_metadata_has_null_values_in_admin_list_and_show(): void
    {
        $admin = User::factory()->admin()->create();
        $newUser = User::factory()->create([
            'role' => User::ROLE_PETUGAS,
            'google_id' => null,
            'last_login_at' => null,
            'last_login_method' => null,
        ]);

        $list = $this->actingAs($admin)->getJson('/api/v1/users');
        $listed = collect($list->json('data'))->firstWhere('id', $newUser->id);
        $this->assertFalse($listed['google_linked']);
        $this->assertNull($listed['last_login_at']);
        $this->assertNull($listed['last_login_method']);
        $this->assertArrayNotHasKey('google_id', $listed);

        $this->getJson('/api/v1/users/'.$newUser->id)
            ->assertOk()
            ->assertJsonPath('data.google_linked', false)
            ->assertJsonPath('data.last_login_at', null)
            ->assertJsonPath('data.last_login_method', null)
            ->assertJsonMissingPath('data.google_id');
    }

    public function test_legacy_admin_user_list_and_show_keep_their_existing_resource_shape(): void
    {
        $admin = User::factory()->admin()->create();
        $linkedUser = User::factory()->create([
            'google_id' => 'legacy-subject-fixture',
            'last_login_at' => '2026-11-18 01:30:00',
            'last_login_method' => 'google',
        ]);

        $list = $this->actingAs($admin)->getJson('/api/users');
        $listed = collect($list->json('data'))->firstWhere('id', $linkedUser->id);
        $this->assertArrayNotHasKey('google_linked', $listed);
        $this->assertArrayNotHasKey('last_login_at', $listed);
        $this->assertArrayNotHasKey('last_login_method', $listed);
        $this->assertArrayNotHasKey('google_id', $listed);

        $this->getJson('/api/users/'.$linkedUser->id)
            ->assertOk()
            ->assertJsonMissingPath('data.google_linked')
            ->assertJsonMissingPath('data.last_login_at')
            ->assertJsonMissingPath('data.last_login_method')
            ->assertJsonMissingPath('data.google_id');
    }
}
