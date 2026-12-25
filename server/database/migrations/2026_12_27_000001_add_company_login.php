<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('companies', function (Blueprint $table) {
            $table->string('slug', 60)->nullable()->unique();
            $table->text('sso')->nullable();
        });

        // Kto prišiel cez firemné prihlásenie, heslo nemá.
        Schema::table('users', fn (Blueprint $table) => $table->string('password')->nullable()->change());

        // Appka potvrdená z firemného prihlásenia vidí len jeho firmu.
        Schema::table('devices', fn (Blueprint $table) => $table
            ->foreignId('company_id')->nullable()->constrained());
        Schema::table('device_requests', fn (Blueprint $table) => $table
            ->foreignId('company_id')->nullable()->constrained());

        Schema::create('identities', function (Blueprint $table) {
            $table->id();
            $table->foreignId('company_id')->constrained();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            // Odtlačok vydavateľa a čísla konta, na veľkosti písmen v ňom záleží.
            $table->char('subject_hash', 64);
            $table->string('email');
            $table->timestamps();
            $table->unique(['company_id', 'subject_hash']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('identities');
        Schema::table('device_requests', fn (Blueprint $table) => $table->dropConstrainedForeignId('company_id'));
        Schema::table('devices', fn (Blueprint $table) => $table->dropConstrainedForeignId('company_id'));
        Schema::table('companies', function (Blueprint $table) {
            $table->dropUnique(['slug']);
            $table->dropColumn(['slug', 'sso']);
        });
    }
};
