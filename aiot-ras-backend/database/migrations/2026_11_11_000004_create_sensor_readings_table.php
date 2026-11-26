<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('sensor_readings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pond_id')->constrained()->cascadeOnDelete();
            $table->foreignId('device_id')->nullable()->constrained()->nullOnDelete();
            $table->dateTime('recorded_at');

            // nullable: pembacaan bisa tidak lengkap, aturan filtrasi butuh "ketiganya ada"
            $table->decimal('ph', 5, 2)->nullable();
            $table->decimal('temperature', 6, 2)->nullable();
            $table->decimal('ammonia', 8, 3)->nullable();
            $table->decimal('turbidity', 8, 2)->nullable();
            $table->decimal('water_level', 8, 2)->nullable();

            $table->timestamps();

            $table->index(['pond_id', 'recorded_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('sensor_readings');
    }
};
