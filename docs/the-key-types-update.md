# The key types update

**Status** — The `codex/key-types-update` branch has key type storage, core
audience reads, the historical backfill, and legacy grant retirement. Owners can
manage key types, share a signed key link, send or edit a direct invitation, and
change a friend's key type with the option to keep past access. The current
composer slice adds individual audience controls, notification choices, and
draft restore for those choices. The remaining audience work, walkthrough, and
final cutover are tracked below.

Giving a friend a key lets them into a world. The owner chooses which key types
can see each post, so they can welcome someone new and keep a journal entry for
close friends. Post types continue to describe the kind of update being shared.

## Target model

- `WorldKeyType` has `id`, `world_id`, `name`, and `color`. The `color` uses
  Enumerize with `green`, `orange`, `pink`, and `blue`.
- New worlds start with `chosen family` (pink), `new friends` (green), and
  `acquaintances` (blue). The cutover also adds `existing friends` (orange) to
  worlds that already exist.
- `WorldKey` belongs to `:type`, a `WorldKeyType`, and keeps its direct world
  association. Keep the unique index on `(world_id, recipient_id)`. Enforce that
  key and invitation types belong to their world with composite foreign keys.
  Mirror `Post`'s type inclusion validation for a model-level error. Require
  `world_keys.type_id` and `world_invitations.key_type_id` in the database after
  the cutover backfill.
- `PostType#name` replaces `label`. Post types still describe the content and
  appear in filters. The post-type form and controller no longer edit access.
- A post lists the key types that can see it in `visible_to_key_type_ids` and
  individual friends who can see it in `visible_to_user_ids`. The renamed
  `hidden_from_user_ids` column keeps individual exclusions. Among current key
  holders, the audience is the union of friends with a matching key type and
  directly included friends, minus excluded friends. An exclusion takes
  precedence over either inclusion.
- `WorldInvitation` and `WorldKeyGrant` take a single `key_type_id` in place of
  `granted_post_type_ids`. Newly signed key links carry the selected key type.
  Retain the old invitation column as `deprecated_granted_post_type_ids` and add
  it to `WorldInvitation.ignored_columns` when the last caller is gone.
- Put retired models under `Deprecated`, with `deprecated_` as the module's
  table name prefix. Retain old grants as `Deprecated::PostTypeGrant`. Put
  retired components under `Components::Deprecated`. Add retained legacy columns
  to each active model's `ignored_columns` once the last caller is gone.

Before release, update [the glossary](../CONTEXT.md) to reflect the new meanings
of key, key type, post type, and recipient. The feature branch already describes
the new rules in [post access](post-access.md).

## Agreed access rules

- Existing keys move to `existing friends`. Historical posts start with an empty
  `visible_to_key_type_ids` array. Populate `visible_to_user_ids` with the
  world’s current key holders who have the matching legacy post-type grant. Keep
  `hidden_from_user_ids` as saved. This preserves each current holder’s access
  at cutover. A friend who first gets a key after cutover gains historical
  access when the owner adds them individually or selects their key type.
- A key can see past and future posts whose audience includes its key type,
  subject to individual exceptions and moderation. `existing friends` is an
  ordinary key type. Owners can select it when issuing a key or sharing a post.
- The composer starts with no key types selected on a new post. A post can be
  saved with an empty audience, which keeps it out of friends' feeds. The
  automatic welcome post selects the three starter types. Owners can edit both
  kinds of individual exception in an advanced panel. Toggling a key type resets
  that type's friends to the new sharing and notification defaults. This clears
  their individual exceptions. Friends with other key types keep their choices.
- The migration applies on deploy. The review dialog opens when the owner enters
  an affected world and returns on later visits until they save it. Owners can
  reclassify friends' keys while preserving their access. Past audiences stay in
  place by default. Owners can opt to add every key type the world has at
  confirmation to every historical post. Keep individual exclusions and add
  exclusions for current key holders outside each post's audience. Clear the
  individual inclusions. Future holders of the selected types can see those
  posts subject to the exclusions. Types created later need to be added
  separately. Owners must save the review before publishing or editing posts,
  changing friends' key types outside the walkthrough, generating key links, or
  sending or editing invitations. See the
  [historical access decision](adr/0003-preserve-historical-post-audiences.md).
- When changing a friend's key type, ask the owner whether the friend should
  keep access to posts shared with their old key type. The option starts
  checked. If checked, add the friend to `visible_to_user_ids` on published
  posts that select the old type and omit the new type. Skip posts that already
  include the friend individually or explicitly exclude them in
  `hidden_from_user_ids`. Posts shared with both types keep their saved
  audience, so removing the new type later can end the friend's access. Apply
  these updates in the same transaction as the key change. Calculate eligibility
  before report suppression. If unchecked, leave the posts' individual audiences
  as saved.
- Revoking a key or leaving a world leaves individual inclusions and exclusions
  on the post. The next saved edit removes exceptions for anyone without a
  current key. If a friend rejoins before that edit, their saved exceptions take
  effect again. Account deletion removes the user's ID from both arrays.
- Owners can create, rename, recolor, and delete key types. In `before_destroy`,
  add a base error if any active key uses the type and a separate base error if
  any pending invitation uses it. Add both errors when both conditions apply,
  then `throw :abort` if either applies. On successful deletion, remove the
  type's ID from post audiences in that world and delete its accepted
  invitations. Deleting an invitation clears the linked key's `invitation_id`
  and leaves the key active. Revoke access by deleting the key itself.
- Old signed key links stop working at cutover. Pending and accepted invitation
  records keep their IDs and receive their world’s `existing friends` type.
  Pending invitations remain redeemable via their invitation page. Accepted
  invitations keep their existing keys. Future invitations specify a key type.
- Anyone with a copied secret post link can still read the unsuppressed post,
  including a signed-out visitor or a friend outside its feed audience. Keep
  author access and the
  [report suppression rule](adr/0001-pending-reports-suppress-their-reportable.md).

## Remaining implementation order

1. Finish the remaining audience work and walkthrough (checkpoints 5 and 6).
   Verify publishing and editing through both walkthrough choices.
2. Verify key management on the release candidate (checkpoint 4). Exercise
   direct invitations, both choices in the key editor, revocation and rejoining,
   and key type settings.
3. Complete [post-type subscriptions](#8-post-type-subscriptions). Split the two
   grant flows first, then ship the signed-in picker and save behavior. Follow
   with the native permission request in checkpoint 8c.
4. Verify audience reads and notification eligibility on the release candidate
   (checkpoint 2).
5. Rehearse the complete candidate and cut over (checkpoint 7). The local
   database rehearsal in checkpoint 3 establishes the migration order and
   rollback behavior. The release rehearsal also covers the operational pause
   and the finished user flows.

## Checkpoints

These checkpoints are for implementation and review on the feature branch. Key
issuance, publishing, and audience reads activate together. GitHub deploys from
`main` after CI passes, so review and rehearse the rollout before merging a
change that activates the new rules.

Kai owns the remaining UI.

### 1. Agree on storage and the cutover approach

Storage, composite foreign keys, and model-level key and invitation type
validation are in place. `WorldKeyType.default_types` supplies the three new
world defaults. New worlds have no pending review. At cutover, existing worlds
with at least one key are pending review for the dialog in checkpoint 6. V1
imports were disabled on `main`.

### 2. Implement the audience rule and wire up reads

Review where the shared rule should live before changing callers. Cover
individual inclusions and exclusions, current keys, owner access, copied links,
and moderation. Wire up feed queries, direct post policy checks, reactions and
replies, unread badges, ordering, and notification audiences. Review post-type
navigation and broadcasts against that rule.

Done when the read paths agree on who can see a post and test against the
approved exceptions. Keep the new reads on the feature branch until cutover.

**Implemented read work**

- `Post.with_recipient_keys` matches type and individual selections through the
  world keys association. `Post.visible_to` composes it with `Post.unreported`
  and author access. The feed and post card use that rule. Copied links keep
  their separate access path.
- `Post#recipients` shares the key scope before moderation. `Post#subscribers`
  applies moderation and respects post-type mutes. Post reporting, reaction
  reads and creation, and reply initiation already check post visibility.
  Replies use the same eligibility rule as reaction creation.
- The old recipient picker and route are gone. The composer submits
  `visible_to_key_type_ids` on create and edit and restores selections from a
  saved draft. Omitting the field on update preserves the selection subject to
  filtering. Clearing the selection removes key type access. An empty audience
  keeps the post in the author's feed.
- Post saves filter and validate all three recipient arrays against the world.
  Changes to either inclusion array trigger post-card replacement broadcasts.
  Favoriting preserves saved recipient exceptions.
- Home computes the latest visible post and unread count per key in one grouped
  query using `Post.with_recipient_keys.unreported`. The last visit limits the
  unread count. Worlds with zero visible posts appear last.
- Owners see every post type in their world. Friends see only types with at
  least one visible post. Unavailable filter IDs fall back to the unfiltered
  feed of posts the viewer can see.
- Deleting a reaction requires ownership of the reaction and visibility of its
  post.
- Async post cards use the authorized card endpoint. The list removes
  placeholders on `401` and `403`. Newly eligible friends see the post on their
  next feed load.
- Post-type editing returns to the originating filter or composer.

**Release verification**

Run the request and browser suites on the full candidate. Coverage includes
filter visibility and fallback, both reaction deletion checks, removal of a
forbidden card from an open feed, and returning to the filtered world or open
composer picker after editing post types. Current notification eligibility is
covered below.

Post notification messages use current audience, moderation, and subscription
eligibility. The delivery job discards an ineligible pending notification. Job
tests cover muting while delivery is pending and verify that revoking a key
blocks delivery while an eligible friend still receives the snippet.

Request tests cover publishing to a selected key type, filtering out types from
another world, and preserving or clearing a selection on update. Browser
coverage includes publishing a restored draft to the selected audience. On
November 27, the full local Rails and browser suite passed all 119 tests.

### 3. Build and rehearse the backfill

`20261123000003` creates the missing key types, preserves key and invitation
IDs, and assigns types to keys and to both pending and accepted invitations. It
uses `post_type_grants` to backfill historical audiences before `20261123000004`
renames the table to `deprecated_post_type_grants`. `Deprecated::PostTypeGrant`
retains the historical records. Keys and post types still clean up their grants
on deletion. The post-type form and controller dropped the grant field.

#### Rehearsal and write boundary (2026-11-23)

The migration runs the backfill, rollback snapshots, and both constraints in one
PostgreSQL transaction. A matching starter name keeps its UUID. The migration
records inserted type IDs and prior colors for recolored rows. It also records
each key and invitation assignment, both post inclusion arrays, and the worlds
whose review flag it sets. Keep the five `cutover_*` tables through the rollback
window. Historical exclusions and legacy grant rows remain in place.

For the release, record the old image and migration version, close ingress, stop
every old web and job process (including schedulers), drain in-flight writes,
and keep queued jobs held. Capture a restorable database backup and the old
cohort and audience comparisons at that boundary. Run `bin/prepare-deployment`
with writers stopped. Verify assignments, exclusions, constraints, legacy grant
counts, and both directions of audience comparison before switching releases.
Exercise mutating checks on a copy. Keep writers stopped through the switch.
Identify any queued legacy jobs incompatible with the new release before
reopening web and job writes.

Before reopening writes, roll back to the recorded old version using the
candidate migration code. Revert the later migrations in reverse order,
including `20261212000000` to restore the pending flag, before reverting
`20261123000004` to restore `post_type_grants` and `20261123000003` to restore
the pre-backfill data and constraints. Continue through the earlier column
renames. Compare schema and rows and exercise legacy reads before restarting the
old image. After new writes, freeze writes and capture the current database
before choosing a forward fix or a reconciled restore. A bare downgrade or
restoring the old backup can lose newly issued keys, redemptions, and audience
edits. Some new audiences cannot be represented by legacy grants.

Two disposable local databases exercised PostgreSQL 17.6. The committed scale
run started with local `main` at `f8a594d4`, schema version `20261122000000`.
Synthetic data covered 20 worlds, 10,000 posts, 500 keys, 620 invitations (500
accepted), 1,340 grants, and 1,000 reports. Across 250,000 in-world post/holder
combinations, all 132,500 pre-moderation pairs and 123,521 moderated pairs
matched after each forward migration. The old release read the same audiences
after full rollback. All columns of the eight seeded tables matched their old
row digests. The restored Rails schema dump matched the old release byte for
byte.

| Local operation                                                     | Elapsed |
| ------------------------------------------------------------------- | ------: |
| Preceding storage migrations                                        | 0.048 s |
| Cutover, including commit                                           | 0.114 s |
| Audience verification                                               | 0.876 s |
| Downtime portion measured (storage + cutover + audience comparison) | 1.038 s |
| Cutover rollback, including commit                                  | 0.155 s |
| Second cutover, including commit                                    | 0.131 s |

The six opt-in checks cover prefilled arrays, mixed review flags, reused types,
association identity, both PostgreSQL constraints, report dismissal, redemption
through the original invitation URL, exact rollback, and replay. Run
`bin/rails test checks/migrations/key_types_cutover_test.rb` with
`RAILS_ENV=test`, `PARALLEL_WORKERS=1`, and `DATABASE_URL` pointing to a
disposable local database named `smallerworld_cutover_rehearsal_*` initialized
from the candidate schema. A separate check signed a link with the old release
and confirmed that the candidate rejected it using the same rehearsal secret.

On November 24, all six opt-in checks passed with the grant rename included in
forward migration, rollback, and replay. The generated schema retained both
composite foreign keys and all three indexes. Account reporting and post-type
deletion both cleaned up historical grants on disposable data. The scale timings
above predate the rename.

The six checks also passed on November 27 against a fresh disposable local
database. That day's manual check opened an old-format signed link in Chrome and
received the invalid-link page with HTTP `400`. The automated link tests cover
malformed links. The migrated invitation test exercises the original invitation
URL.

Checkpoint 7 still needs to measure the full operational pause, including the
backup, process stop/start, release command, queued jobs, and traffic switch
with the complete release candidate.

The earlier rollback rehearsals predate `20261129000000`, which replaces `quiet`
with `notify_by_default` and backfills notification recipients. The rollback
reverses the boolean conversion before restoring the old column name and
default. The opt-in check at
`checks/migrations/post_notification_defaults_test.rb` passed on a disposable
local database with both quiet and notifying posts. Include this migration in
the full pre-write rollback rehearsal.

### 4. Implement key issuance and management

The share screen lets an owner select a key type and shows a QR code and a
copyable link. A signed-in friend can redeem the link immediately. A signed-out
friend can save it with their phone number, then redeem it from Home after
signing in. Browser tests cover both paths using the test sign-in helper. Owners
can select a key type when sending or editing a direct invitation. Sending from
a friend's world returns the owner there, with the friends list as the fallback.

The friends list shows each friend's type, and owners can change it in the key
editor. The checked-by-default option previews how many posts the friend would
otherwise lose and adds individual inclusions for those posts in the key change
transaction. A model test covers preservation for a post shared only with the
old type, a post shared with both types, and an explicit exclusion. Request
tests cover the feed change without preservation, denial of a friend's attempt
to change their own key, and revocation.

Owners can manage key types from the friends list and add or edit them while
sharing a key. The key editor also links to each type's edit page. A key type
needs a name that's unique in its world and a selected color.

The model blocks deletion for active keys and pending invitations. If a key has
changed type, removing the old type deletes the accepted invitation and leaves
the key in place. Tests also cover removal of the old type from post audiences.
The last key type can be removed when deleting the world. Removing that type on
its own is blocked. The model test verifies that an active key and a pending
invitation both report errors even when they use the world's last key type.

On the release candidate, verify direct invitation create and edit, both key
editor choices with a nonzero preservation count, revocation and rejoining, and
key type settings. The browser suite covers signed key links and their
redemption. It has no dedicated coverage for these owner flows or for rejoining
after revocation.

### 5. Implement publishing and audience editing

The composer supports zero or more key types. Its advanced settings show each
friend as hidden, shared, or shared with a notification. Create, update, and
draft restore accept individual inclusions, exclusions, and notification
choices. Publishing and editing queue notifications for eligible selected
recipients without an existing notification for the post. The edit preview shows
who will be newly notified. Development seeds use the current audience fields,
including a post-cutover example in Blair's world.

`Post#type_subscribers` scopes current key recipients by their mute preferences.
`Post#subscribers` adds the post audience and moderation checks. The advanced
friend controls expose accessible names and their pressed state.

Browser coverage exercises both individual exceptions through the recipient
feeds, the edit preview and notification enqueue, live post-type changes, and
restoring a draft with advanced sharing and notification choices.

On December 8, the full suite passed serially with 133 tests and 714 assertions.
TypeScript, Sorbet, and DSL RBI verification also passed. A parallel run timed
out in the first-world and key invitation browser flows. Recheck their waits
under parallel load as a follow-up.

#### Remaining before release

Give the welcome post the three starter types and remove user IDs from saved
exceptions on account deletion. Verify that audience edits refresh post items
safely. Verify that the review redirects an owner who tries to publish or edit a
post in a pending world.

Decide whether drafts saved before notification choices existed should inherit
the notification default. Verify keyboard navigation and announcements in
advanced settings. Align the design guide with the navigation bar back-button
variant if the ghost variant is retained.

After the new-post recipient controls ship:

- Make each read-only friend exception badge open a menu. `remove` clears that
  friend's exception and returns them to their key's setting.
  `show in advanced settings` opens the dialog at that friend's row.
- Add a `beta` tag to the secret link control.

### 6. Add the key types review dialog

The cutover records `key_types_review_cutoff` while writers are paused. The
dialog opens for the owner of a pending world on each visit. Saving the review
applies key reclassifications, optionally adds all current key types to posts
created before the cutoff, and stamps `key_types_reviewed_at` in one
transaction. Friends continue to read according to their keys.

The server redirects gated owner requests to the pending world's home with no
flash. Editor and form visits use 302, and submissions use 303. World home, the
review submission, and key-type management remain reachable. Friends can still
redeem existing invitations and valid key links.

Request coverage exercises the owner-only submission, reclassification with the
switch off, the cutoff and exclusions with the switch on, replay, and a stale
key type selection. Verify the dialog on web and in the iOS shell on the release
candidate.

### 7. Rehearse and cut over

Rehearse with the full release candidate, and production-like data. Verify how
to stop the old web and job processes, handle queued work, and keep legacy
writers stopped through the switch. Verify the final backfill before activating
the new read and write paths together. Check signed-in and phone-based key
acceptance, old links, publishing, audience edits, and revocation on the
candidate release.

Plan rollback separately before and after owners can write using the new model.
Before that point, rehearse restoring the pre-cutover state and verify the old
release can use it. After that point, an old image cannot interpret newly issued
keys and new audience edits. Agree on a recovery procedure that preserves those
writes. Run the legacy renames with old processes stopped. Recheck retained
grant counts, key revocation, and post-type deletion on the full candidate. Done
when the rollout and recovery procedures are verified and the new access model
is live.

### 8. Post-type subscriptions

Keep `world_keys.muted_post_type_ids`. The picker lets a friend explicitly
choose subscriptions at acceptance. `WorldKey#subscribed_post_type_ids=` stores
the world’s current post types minus the selected IDs as mutes. Post types
created later are subscribed by default. Mutes affect notifications only. No
subscription migration or backfill is needed.

#### 8a. Separate key acceptance from saving an invitation

Landed locally in `506bc89e`. Signed-in acceptance uses a form bound to a
`WorldKey`, while signed-out web saving uses a form bound to a
`WorldInvitation`.

- **Signed in** — accept a verified grant into the current account by creating a
  `WorldKey`. Direct invitations and saved invitations reach this same flow via
  `WorldInvitationsController#show`.
- **Signed out on the web** — save a `WorldInvitation` by phone number for later
  redemption after installing the app and signing in or creating an account.
  Preserve the web confirmation and install link. Saving neither creates a key
  nor asks about notifications.
- **Signed out in Hotwire Native** — require sign-in when opening the signed
  grant. Sign-in and account registration return to the original signed grant
  through the default authentication return URL. Skip saving an invitation.

#### 8b. Choose subscriptions when accepting a key

In the signed-in `Components::AcceptWorldKeyGrantForm`, group the world's post
types under “notify me when there's a new” using shadcn checkbox cards with
badge padding and `flex flex-wrap justify-center`. Check every current type by
default. Hide the group when the world has no post types.

Submit `world_key[subscribed_post_type_ids][]` and apply it through the
subscription setter when creating the key. Drop blank values. An empty array or
the form's blank-only submission mutes every current type. An omitted field
keeps the original default of subscribing to every current type.

Verify a partial selection through a direct invitation, full and empty
selections through signed links, and a selection when redeeming an invitation
saved by phone. Check that choosing zero types still lets the friend read posts
shared with their key type. Recheck queued delivery eligibility for
subscriptions, audience, and moderation during the release rehearsal.

#### 8c. Request notification permission in Hotwire Native

On submission in Hotwire Native, use the notifications bridge to request system
push permission only when push notifications are disabled and at least one post
type is selected. Ignore blank checkbox values. Keep key acceptance independent
of the permission response. Verify bridge availability, OS permission states,
and the timing of the request across the Turbo redirect after 8b is in place.

## Deprecations already on main

- V1 post imports were disabled in `f193d832`. The import route and world page
  entry point were removed, and the job and component moved under `Deprecated`.
  An After Party task discards unfinished imports under both job names and
  aborts if any are still claimed. See the
  [import retirement runbook](v1-migration.md#retiring-post-imports). Keep
  existing imported posts and their V1 metadata. Any future importer needs its
  own audience selection.
- World Cards were retired in `aaa041d1`. The model is `Deprecated::WorldCard`
  and the table is `deprecated_world_cards`.

## How to hand off a checkpoint

Kai starts each checkpoint with a separate agent. The agent should read this
plan, `AGENTS.md`, and the docs named there, then return with the exact behavior
and files it proposes to change. Pause for Kai’s feedback before the first edit
and again before expanding the agreed scope or making a new schema, access, or
UI choice. Keep the diff focused on the agreed checkpoint. Follow the repo's
approval process for each proposed test and regenerate affected Sorbet RBIs.
Close the checkpoint with the diff, verification results, and the decisions the
next agent needs.
