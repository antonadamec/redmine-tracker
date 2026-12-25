<?php

namespace App\Http\Controllers\Api;

use App\Models\Membership;
use App\Models\TimeEntry;
use App\Support\MemberStore;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class EntryController
{
    public function __construct(private MemberStore $store) {}

    public function index(Request $request, Membership $membership): JsonResponse
    {
        $since = $request->validate(['since' => ['integer', 'min:0']])['since'] ?? null;

        return response()->json((object) $this->store->entries($membership, $since === null ? null : (int) $since));
    }

    public function show(Membership $membership, string $uid): JsonResponse
    {
        return response()->json($this->store->entry($membership, $uid)?->node());
    }

    /** Podmienený zápis: hlavička If-Match nesie verziu, z ktorej úprava vychádza. */
    public function update(Request $request, Membership $membership, string $uid): JsonResponse
    {
        $expected = $request->header('If-Match');
        abort_unless($expected !== null && ctype_digit($expected), 428, 'Chýba verzia záznamu.');
        $written = $this->store->putEntries($membership, [$uid => $request->validate(TimeEntry::rules())], (int) $expected);
        abort_if($written === null, 412, 'Záznam sa medzitým zmenil.');

        return response()->json($written[$uid]);
    }

    /** Nové záznamy naraz. */
    public function store(Request $request, Membership $membership): JsonResponse
    {
        $request->validate(['entries' => ['required', 'array', 'max:200']]);
        $nodes = [];
        foreach ($request->input('entries') as $uid => $node) {
            abort_unless(is_array($node) && preg_match('/^[0-9a-f]{32}$/D', (string) $uid) === 1, 422, 'Neplatný záznam.');
            $nodes[(string) $uid] = Validator::make($node, TimeEntry::rules())->validate();
        }

        return response()->json($this->store->putEntries($membership, $nodes));
    }
}
