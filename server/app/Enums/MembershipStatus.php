<?php

namespace App\Enums;

enum MembershipStatus: string
{
    /** Pripojil sa kľúčom firmy a správca ho ešte neschválil. */
    case Pending = 'pending';
    case Active = 'active';
    case Suspended = 'suspended';

    public function label(): string
    {
        return match ($this) {
            self::Pending => 'Čaká na schválenie',
            self::Active => 'Aktívne',
            self::Suspended => 'Bez prístupu',
        };
    }
}
