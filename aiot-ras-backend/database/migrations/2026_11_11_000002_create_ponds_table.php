<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('ponds', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('location')->nullable();
            // auto | manual
            $table->string('control_mode', 10)->default('auto');

            // desired = perintah sistem; actual = dikonfirmasi perangkat lewat ack (null = belum ada ack)
            $table->boolean('filtration_desired')->default(false);
            $table->boolean('filtration_actual')->nullable();
            $table->timestamp('filtration_actual_at')->nullable();
            $table->boolean('fill_valve_desired')->default(false);
            $table->boolean('fill_valve_actual')->nullable();
            $table->timestamp('fill_valve_actual_at')->nullable();

            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ponds');
    }
};
