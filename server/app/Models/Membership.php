<?php

namespace App\Models;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['user_id', 'role', 'status'])]
#[Hidden(['redmine_key'])]
class Membership extends Model
{
    protected static function booted(): void
    {
        // Odkaz na heslo mohol vydať správca jedinej firmy, kam konto patrilo.
        // Do ďalšej firmy sa ním dostať nesmie.
        static::created(fn (Membership $membership) => PasswordLink::where('user_id', $membership->user_id)->delete());
    }

    protected function casts(): array
    {
        return ['role' => Role::class, 'status' => MembershipStatus::class, 'redmine_key' => 'encrypted'];
    }

    public function company(): BelongsTo
    {
        return $this->belongsTo(Company::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function active(): bool
    {
        return $this->status === MembershipStatus::Active && $this->company->active;
    }

    public function pending(): bool
    {
        return $this->status === MembershipStatus::Pending && $this->company->active;
    }

    public function isAdmin(): bool
    {
        return $this->role === Role::Admin && $this->active();
    }
}
