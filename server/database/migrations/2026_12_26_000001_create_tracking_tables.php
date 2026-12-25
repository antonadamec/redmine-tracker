<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('companies', function (Blueprint $table) {
            // Prázdne = oznamy o zmenách posiela server sám.
            $table->text('firebase')->nullable();
        });

        Schema::table('memberships', function (Blueprint $table) {
            $table->text('redmine_key')->nullable();
            // Rastú pri každom zápise, zariadenie si pýta len to, čo je nové.
            $table->unsignedBigInteger('entries_version')->default(0);
            $table->unsignedBigInteger('settings_version')->default(0);
        });

        // Prihlásené appky. V databáze je len odtlačok tokenu.
        Schema::create('devices', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('name');
            $table->char('token_hash', 64)->unique();
            $table->timestamp('last_used_at')->index();
            $table->timestamps();
        });

        // Appka čaká, kým ju človek v prehliadači potvrdí.
        Schema::create('device_requests', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('code', 20)->unique();
            $table->char('secret_hash', 64)->unique();
            $table->foreignId('user_id')->nullable()->constrained()->cascadeOnDelete();
            $table->timestamp('expires_at')->index();
        });

        // Časy sú v milisekundách od roku 1970, tak ako ich majú zariadenia.
        Schema::create('time_entries', function (Blueprint $table) {
            $table->foreignId('membership_id')->constrained()->cascadeOnDelete();
            $table->char('uid', 32);
            $table->unsignedBigInteger('version');
            $table->boolean('deleted')->default(false);
            $table->string('status', 10)->default('draft');
            $table->unsignedBigInteger('issue_id')->default(0);
            $table->text('issue_subject')->nullable();
            $table->string('project')->nullable();
            $table->unsignedBigInteger('activity_id')->nullable();
            $table->string('activity_name')->nullable();
            $table->text('comment')->nullable();
            $table->bigInteger('start_ms')->nullable();
            $table->bigInteger('end_ms')->nullable();
            $table->unsignedBigInteger('redmine_id')->nullable();
            $table->unsignedBigInteger('submit_after_id')->nullable();
            $table->bigInteger('sent_ms')->nullable();
            $table->bigInteger('changed_ms');
            $table->string('device_id', 64);
            $table->string('device_name')->nullable();
            $table->primary(['membership_id', 'uid']);
            $table->index(['membership_id', 'version']);
            $table->index(['membership_id', 'start_ms']);
        });

        // Neprítomnosti, pracovný fond, obľúbené a predvoľby.
        Schema::create('member_settings', function (Blueprint $table) {
            $table->foreignId('membership_id')->constrained()->cascadeOnDelete();
            $table->string('name', 100);
            $table->text('value');
            $table->primary(['membership_id', 'name']);
        });
    }

    public function down(): void
    {
        foreach (['member_settings', 'time_entries', 'device_requests', 'devices'] as $table) {
            Schema::dropIfExists($table);
        }
        Schema::table('memberships', fn (Blueprint $table) => $table
            ->dropColumn(['redmine_key', 'entries_version', 'settings_version']));
        Schema::table('companies', fn (Blueprint $table) => $table->dropColumn('firebase'));
    }
};
