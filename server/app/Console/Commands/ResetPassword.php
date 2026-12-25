<?php

namespace App\Console\Commands;

use App\Models\PasswordLink;
use App\Models\User;
use App\Support\TwoFactor;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

/** Záchrana, keď heslo zabudne jediný správca. */
#[Signature('tracker:heslo {email} {--bez-2fa : Vypne aj dvojfázové overenie}')]
#[Description('Vypíše jednorazový odkaz na nastavenie hesla')]
class ResetPassword extends Command
{
    public function handle(): int
    {
        $user = User::firstWhere('email', mb_strtolower($this->argument('email')));
        if (! $user) {
            $this->error('Také konto tu nie je.');

            return self::FAILURE;
        }
        $this->line(PasswordLink::issue($user));
        if ($this->option('bez-2fa')) {
            app(TwoFactor::class)->disable($user);
            $this->line('Dvojfázové overenie je vypnuté.');
        }

        return self::SUCCESS;
    }
}
