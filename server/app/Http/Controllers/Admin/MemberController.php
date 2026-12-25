<?php

namespace App\Http\Controllers\Admin;

use App\Enums\MembershipStatus;
use App\Enums\Role;
use App\Models\Company;
use App\Models\Invitation;
use App\Models\Membership;
use App\Models\PasswordLink;
use App\Support\TwoFactor;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class MemberController
{
    public function index(Company $company): View
    {
        $members = $company->memberships()->with(['user', 'company'])->get()->sortBy('user.name');

        return view('admin.members', [
            'company' => $company,
            'pending' => $members->where('status', MembershipStatus::Pending),
            'members' => $members->where('status', '!==', MembershipStatus::Pending),
            'invitations' => $company->invitations()->where('expires_at', '>', now())->orderBy('email')->get(),
        ]);
    }

    public function invite(Request $request, Company $company): RedirectResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email:filter', 'max:255'],
            'role' => ['required', Rule::enum(Role::class)],
        ]);
        $email = mb_strtolower($data['email']);

        return $this->withLink($company, Invitation::issue($company, $email, Role::from($data['role'])),
            "Pozvánka pre {$email} je pripravená.", Invitation::DAYS);
    }

    public function uninvite(Company $company, Invitation $invitation): RedirectResponse
    {
        $invitation->delete();

        return back()->with('status', "Pozvánka pre {$invitation->email} je zrušená.");
    }

    public function edit(Company $company, Membership $membership): View
    {
        return view('admin.member', ['company' => $company, 'membership' => $membership]);
    }

    public function update(Request $request, Company $company, Membership $membership): RedirectResponse
    {
        $data = $request->validate([
            'role' => ['required', Rule::enum(Role::class)],
            'active' => ['boolean'],
        ]);

        DB::transaction(function () use ($request, $company, $membership, $data) {
            // Zámok na oboch členstvách: dvaja správcovia si nesmú naraz vziať
            // práva navzájom a nechať firmu bez správcu.
            $locked = $company->memberships()
                ->whereIn('user_id', [$request->user()->id, $membership->user_id])
                ->orderBy('id')->lockForUpdate()->get()->keyBy('user_id');
            $actor = $locked->get($request->user()->id);
            // Vlastnú rolu ani prístup si správca nezmení, vymkol by sa.
            abort_unless($actor?->isAdmin() && ! $actor->is($membership), 403);

            $locked[$membership->user_id]->update([
                'role' => $data['role'],
                'status' => ($data['active'] ?? false) ? MembershipStatus::Active : MembershipStatus::Suspended,
            ]);
        });

        return redirect()->route('admin.members', $company)
            ->with('status', "Konto {$membership->user->email} je uložené.");
    }

    /** Zmazať sa dá len žiadosť. Kto už vo firme bol, stratí iba prístup. */
    public function reject(Company $company, Membership $membership): RedirectResponse
    {
        $deleted = $company->memberships()
            ->where(['id' => $membership->id, 'status' => MembershipStatus::Pending])->delete();
        abort_unless($deleted === 1, 409);

        return redirect()->route('admin.members', $company)
            ->with('status', "Žiadosť od {$membership->user->email} je zamietnutá.");
    }

    public function passwordLink(Request $request, Company $company, Membership $membership): RedirectResponse
    {
        $this->authorizeReset($request, $company, $membership);

        return $this->withLink($company, PasswordLink::issue($membership->user),
            "Odkaz na nové heslo pre {$membership->user->email} je pripravený.", PasswordLink::DAYS);
    }

    public function disableTwoFactor(Request $request, Company $company, Membership $membership, TwoFactor $twoFactor): RedirectResponse
    {
        $this->authorizeReset($request, $company, $membership);
        $twoFactor->disable($membership->user);

        return back()->with('status', "Konto {$membership->user->email} má dvojfázové overenie vypnuté.");
    }

    private function authorizeReset(Request $request, Company $company, Membership $membership): void
    {
        // Na vlastnom konte sa heslo aj overenie menia so znalosťou hesla.
        abort_unless($membership->status === MembershipStatus::Active
            && $membership->user_id !== $request->user()->id
            && $membership->user->belongsOnlyTo($company), 403);
    }

    private function withLink(Company $company, string $link, string $status, int $days): RedirectResponse
    {
        return redirect()->route('admin.members', $company)
            ->with(['status' => $status, 'link' => $link, 'days' => $days]);
    }
}
