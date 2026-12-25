<?php

namespace App\Support;

use DomainException;

class InternalAddress extends DomainException
{
    public function __construct()
    {
        parent::__construct('Táto adresa je vo vnútornej sieti. Povoliť ju môže správca servera v časti Celý server.');
    }
}
