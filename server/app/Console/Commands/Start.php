<?php

namespace App\Console\Commands;

use App\Support\Installation;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

/** Spúšťa sa pri každom štarte kontajnera, pokojne vo viacerých kópiách naraz. */
#[Signature('tracker:start')]
#[Description('Počká na databázu, upraví jej štruktúru a vypíše inštalačný kód')]
class Start extends Command
{
    public function handle(Installation $installation): int
    {
        for ($attempt = 1; ; $attempt++) {
            try {
                DB::select('select 1');
                break;
            } catch (QueryException $e) {
                if ($attempt === 30) {
                    $this->error('Databáza neodpovedá: '.$e->getPrevious()?->getMessage());

                    return self::FAILURE;
                }
                DB::purge();
                sleep(2);
            }
        }

        $mysql = DB::getDriverName() === 'mysql';
        if ($mysql && DB::scalar("select get_lock('tracker_start', 300)") !== 1) {
            $this->error('Databázu práve upravuje iná kópia servera.');

            return self::FAILURE;
        }
        try {
            if ($this->call('migrate', ['--force' => true]) !== self::SUCCESS) {
                return self::FAILURE;
            }
            if (! $installation->installed()) {
                $this->call('tracker:kod');
            }
        } finally {
            if ($mysql) {
                DB::select("select release_lock('tracker_start')");
            }
        }

        return self::SUCCESS;
    }
}
