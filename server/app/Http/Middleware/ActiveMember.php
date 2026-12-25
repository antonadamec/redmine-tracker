<?php

namespace App\Http\Middleware;

use App\Models\Membership;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Pustí len aktívneho člena firmy z adresy a podá jeho členstvo ďalej. */
class ActiveMember
{
    public function handle(Request $request, Closure $next): Response
    {
        $membership = $request->user()->memberships()->with('company')
            ->where('company_id', (int) $request->route('company'))->first();
        abort_unless((bool) $membership?->active(), 403, 'Do tejto firmy nemáte prístup.');
        app()->instance(Membership::class, $membership);

        // Do akcií ide členstvo, číslo firmy už netreba.
        $request->route()->forgetParameter('company');

        return $next($request);
    }
}
