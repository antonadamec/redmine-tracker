<?php

namespace App\Console\Commands;

use App\Support\Installation;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

#[Signature('tracker:kod')]
#[Description('Vypíše jednorazový kód pre inštalačného sprievodcu')]
class ShowCode extends Command
{
    public function handle(Installation $installation): int
    {
        if ($installation->installed()) {
            $this->info('Server je už nainštalovaný, kód netreba.');

            return self::SUCCESS;
        }
        $this->newLine();
        $this->line('  ==================================================');
        $this->line('   Inštalačný kód:  '.$installation->code());
        $this->line('   Zadajte ho na '.config('app.url').'/instalacia');
        $this->line('   Platí raz, najviac '.Installation::CODE_HOURS.' hodín.');
        $this->line('  ==================================================');
        $this->newLine();

        return self::SUCCESS;
    }
}
