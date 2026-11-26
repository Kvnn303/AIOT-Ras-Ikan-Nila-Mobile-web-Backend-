<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('alerts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pond_id')->constrained()->cascadeOnDelete();
            $table->string('parameter', 30);
            // low | high
            $table->string('direction', 10);
            $table->decimal('value', 8, 3);
            $table->dateTime('triggered_at');
            // terisi saat parameter kembali normal; null = peringatan masih aktif
            $table->dateTime('resolved_at')->nullable();
            $table->timestamps();

            // mendukung cek "tidak boleh duplikat selama masih aktif"
            $table->index(['pond_id', 'parameter', 'resolved_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('alerts');
    }
};
