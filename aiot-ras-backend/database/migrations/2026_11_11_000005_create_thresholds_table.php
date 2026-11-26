<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('thresholds', function (Blueprint $table) {
            $table->id();
            // ph | temperature | ammonia | turbidity | water_level
            $table->string('parameter', 30)->unique();
            // null berarti tidak ada batas di sisi itu
            $table->decimal('min_value', 8, 3)->nullable();
            $table->decimal('max_value', 8, 3)->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('thresholds');
    }
};
