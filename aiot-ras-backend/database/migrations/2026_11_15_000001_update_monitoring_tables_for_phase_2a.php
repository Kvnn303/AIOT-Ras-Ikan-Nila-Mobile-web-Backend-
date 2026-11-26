<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     * Penyesuaian skema domain monitoring Tahap 2A:
     * - sensor_readings: penambahan parameter dissolved_oxygen (DO).
     * - thresholds: normal_min, normal_max, danger_min, danger_max (global threshold).
     * - alerts: level (warning|danger), message, read_at.
     */
    public function up(): void
    {
        Schema::table('sensor_readings', function (Blueprint $table) {
            $table->decimal('dissolved_oxygen', 8, 2)->nullable()->after('water_level');
        });

        Schema::table('thresholds', function (Blueprint $table) {
            $table->decimal('normal_min', 8, 3)->nullable()->after('parameter');
            $table->decimal('normal_max', 8, 3)->nullable()->after('normal_min');
            $table->decimal('danger_min', 8, 3)->nullable()->after('normal_max');
            $table->decimal('danger_max', 8, 3)->nullable()->after('danger_min');

            if (Schema::hasColumn('thresholds', 'min_value')) {
                $table->dropColumn(['min_value', 'max_value']);
            }
        });

        Schema::table('alerts', function (Blueprint $table) {
            $table->string('level', 10)->default('warning')->after('parameter');
            $table->string('message', 255)->nullable()->after('value');
            $table->timestamp('read_at')->nullable()->after('resolved_at');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('alerts', function (Blueprint $table) {
            $table->dropColumn(['level', 'message', 'read_at']);
        });

        Schema::table('thresholds', function (Blueprint $table) {
            $table->dropColumn(['normal_min', 'normal_max', 'danger_min', 'danger_max']);
            $table->decimal('min_value', 8, 3)->nullable();
            $table->decimal('max_value', 8, 3)->nullable();
        });

        Schema::table('sensor_readings', function (Blueprint $table) {
            $table->dropColumn('dissolved_oxygen');
        });
    }
};
