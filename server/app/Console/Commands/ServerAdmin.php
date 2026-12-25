<?php

namespace App\Console\Commands;

use App\Models\User;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

#[Signature('tracker:spravca {email} {--odobrat : Práva odoberie}')]
#[Description('Spraví z konta správcu servera')]
class ServerAdmin extends Command
{
    public function handle(): int
    {
        $user = User::firstWhere('email', mb_strtolower($this->argument('email')));
        if (! $user) {
            $this->error('Také konto tu nie je.');

            return self::FAILURE;
        }
        $user->forceFill(['server_admin' => ! $this->option('odobrat')])->save();
        $this->info($user->server_admin ? 'Konto je správcom servera.' : 'Konto už nie je správcom servera.');

        return self::SUCCESS;
    }
}
