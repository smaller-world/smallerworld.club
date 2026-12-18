# Testing

The suite uses Minitest with fixtures and builder helpers. Run it with
`mise run test` (unit/integration) and `mise run test:system` (browser). CI runs
both suites with `mise run test:all`.

## Propose and approve tests before writing them

1. Identify the promised behavior and its source, such as a product decision,
   issue, ADR, or reported regression. Ask Kai to decide when the expected
   outcome is ambiguous. Existing code can help identify the boundary and likely
   failure modes.
2. Propose each test in Given/When/Then pseudocode. Name the actor, the
   behavior, the public interface under test, the observable outcome, and a
   plausible regression this test would catch. Point to overlapping tests and
   explain what the proposed case adds. Use a small state or sequence diagram
   when roles, state transitions, or concurrent requests are hard to follow.
3. Wait for Kai's explicit approval before adding a test or changing the
   behavior or public interface an existing test verifies. Routine setup
   refactors, selector repairs that preserve the assertion, and reruns can
   proceed directly.
4. For an approved new behavior or bug fix, write one test and confirm it fails
   for the expected reason. Make the smallest behavior change that passes it,
   then refactor with the test green. For existing behavior, check that the
   assertion can detect the regression you named, for example with a temporary
   local change that you revert.

Before proposing a case, ask what breaks if the test is removed. Two tests
exercise the same case if they establish the same promise and catch the same
failure at the same boundary. Separate cases earn their place through a
different actor, state, outcome, entry point, or plausible failure. Browser
coverage of a critical user flow may intentionally repeat a lower-level case.

When several rules can reject the same request, keep a case where each rule is
the sole reason for rejection. Keep a combined case if it protects a distinct
outcome or a known regression. Keep verification replay through an actual
successful sign-in so it also checks that the sign-in consumes the code.

When a rejected submission can be retried, check what the corrected request
actually saves. The registration retry reads the saved name by verified phone
number, and the browser case covers the full journey from requesting a code
through reaching home.

Assert outcomes through the selected interface. In a request test, this can be
rendered content, a subsequent request, or a durable state change the action
promises. In a model test, it can be the result of a public domain operation.
Use independently specified expectations. Use stable browser controls and
observable state, and keep CSS classes, callback registration, storage layout,
and intermediate JavaScript state out of assertions unless they are part of the
contract under test. Simulate external services and otherwise unreachable
failures at the narrowest practical boundary. The verification request simulates
Turnstile rejecting a token and checks the redirect and absence of a new
request. The onboarding browser test exercises successful issuance and use of
the code. The recipient-selection test checks both friends' feeds after
submission, so it can detect an incorrect audience without depending on the
stored form of the selection. When the same content has separately authorized
endpoints, test the boundary that can fail on its own. The post-card case makes
a direct frame request and checks that denial also omits the post body. The feed
case additionally checks that a signed-in user without a key receives a denial
response. When an invitation promises limited access, accept it through the
public endpoint and check both granted and excluded content in the recipient's
feed. For a rejected access change, check the response and the saved grants. For
a page that loads content through a Turbo Frame, assert the frame's source on
the page and the rendered content at the feed endpoint. The world-page test
checks the connection between the two requests. For a machine-consumed response,
parse the response and check the fields the client relies on. The Apple
association test checks the app identifier and which rules take precedence.

For ordering with exclusions, include an excluded record that would change the
result if it were counted. When multiple exclusions have separate rules, make
each excluded record capable of changing the order on its own.

Skip standalone checks that exercise Rails' built-in validators on their own.
For custom validation logic, cover the general rule once. Exercise validation
through a public flow when it protects a distinct user outcome.

For a transition that changes what another actor can see, verify that the first
state took effect and observe the result through that actor's public interface
on both sides of the transition. The admin reversal test checks the recipient's
feed before and after dismissal. The key revocation test checks the member's
feed before and after the owner revokes the key. Keep a separate model case when
it protects a distinct contract, such as recording the moderator and resolution
time. To cover report submission, create the report through the request under
test so the feed assertions also detect a submission that never saves a report.

For local-date behavior, freeze time where the requested time zone and the
likely fallback are on different dates. Assert the expected dates in the public
response. The reflections dock request uses this setup to catch a UTC fallback.

For a private save, reopen the resource in a separate request and check what the
editor displays. Give another author an entry for the same date when that date
is part of the lookup, so the test exercises both persistence and ownership.

When an email's recipient or link is part of the behavior, run the queued mail
through the test adapter and inspect the delivered message. Use the configured
destination and the target resource's public URL as expectations.

## Test types and when to use each

- **Model tests** (`test/models/`, `ActiveSupport::TestCase`) — business rules
  exposed by a public model operation, such as which posts a key grants or what
  survives a failed write. These can use the real test database.
- **Controller tests** (`test/controllers/`, `ActionDispatch::IntegrationTest`)
  — requests focused on one controller, including routing, policy checks, and
  rendered Phlex HTML. Use the matching controller's file when another request
  just verifies the outcome, such as reading the feed after revoking a key.
- **Integration tests** (`test/integration/`, `ActionDispatch::IntegrationTest`)
  — workflows or rules that span controllers, such as registration across
  verification, account creation, and sign-out, or admin access across routes.
- **System tests** (`test/system/`, `ApplicationSystemTestCase`) — a real
  browser via Capybara + Playwright. Use for critical user goals end to end and
  for browser behavior a request test cannot observe, such as resuming a draft
  or reacting without a reload. Drive the flow to its user-visible outcome, even
  when a faster test covers some of the same steps.

For asynchronous browser steps, wait for an observable change tied to the
action. The draft test gives successive saves different clock times so each wait
can distinguish a fresh confirmation from the previous one. For infinite scroll,
wait for the first page to load before checking that a later item is absent.
After scrolling, check that the later item appears and an item from the first
page is still present.

### Opt-in checks

Keep the regular CI suite in `test/`. Put automated checks that are run manually
in `checks/`, using the usual `_test.rb` suffix. Both use `RAILS_ENV=test` and
the existing test helpers. Rails' normal discovery and `test:all` search under
`test/`, so files in `checks/` are excluded without custom filtering.

| Command                     | Directory             | Purpose                                    |
| --------------------------- | --------------------- | ------------------------------------------ |
| `mise run test:ui`          | `checks/ui/`          | Browser checks for component compatibility |
| `mise run test:seeds`       | `checks/seeds/`       | Development baseline and seed isolation    |
| `mise run test:development` | `checks/development/` | Development account switching and guards   |
| `mise run test:optional`    | `checks/`             | All opt-in checks                          |

Run the relevant checks when changing components or development seeds.
Individual files also work:
`bin/rails test checks/seeds/development_data_test.rb`. Development tooling
checks live in `checks/development/`, outside Rails' normal `test/` discovery.
These include the account-switching route and controller environment guards.

## Fixtures

Start with the records in `test/fixtures/`. Rails loads them for every test. Use
fixture labels for relationships and lookups. Keep the state that explains the
scenario in the test itself.

```mermaid
flowchart LR
  bob["bob"] -->|owns| one["bobs_world_one"]
  bob -->|owns| two["bobs_world_two"]
  bob -->|uses| bp["bobs_phone"]
  sue["sue"] -->|owns| sw["sues_world"]
  sue -->|uses| sp["sues_phone"]
  sue -->|uses| st["sues_tablet"]
  jane["jane (no worlds or devices)"]
```

| World            | Post type labels                                                        | Key type labels                                                |
| ---------------- | ----------------------------------------------------------------------- | -------------------------------------------------------------- |
| `bobs_world_one` | `bobs_first_journal_entry`                                              | `bobs_close_friends`                                           |
| `bobs_world_two` | `bobs_second_journal_entry`, `bobs_poem`, `bobs_invitation`, `bobs_ask` | `bobs_chosen_family`, `bobs_new_friends`, `bobs_acquaintances` |
| `sues_world`     | `sues_journal_entry`                                                    | `sues_new_friends`                                             |

Use Bob's second world for the standard types, his first for a single type or a
second world with the same owner, and Sue's for a different owner. Jane can
create her first world. A key type alone grants no access. Everyone starts
without keys, invitations, or posts. Create those records where the test needs
them so the audience and starting access are clear.

```ruby
world = worlds(:bobs_world_two)
friend = users(:sue)
key = create_member_key(world:, recipient: friend)
post = create_post(world:, visible_to_key_type_ids: [ key.type_id ])
```

Use `post_types(:bobs_second_journal_entry)` or
`world_key_types(:bobs_chosen_family)` when you need a specific type. Fixture
loading skips creation callbacks. Use `create_world` when the intro post,
creation time, or creation callbacks matter.

Fixture worlds have real icons via `test/fixtures/active_storage/`, backed by
the `test_fixtures` storage service and portraits in `test/fixtures/files/` that
link to development seed images. Add a matching attachment with the world's
fixture label as its `record:` when adding a world. Update this map when the
shared setup changes. Run `mise run tapioca:dsl` when adding a fixture file so
Sorbet knows its accessor.

## Builder helpers

Defined in `test/test_helpers/world_test_helper.rb`. Dumb and composable —
combine them to express a scenario; they contain no conditional logic.

- `create_world(owner:, name: nil)` — world with a seed portrait attached.
- `create_member_key(world:, recipient:)` — gives the recipient a key of the
  world's `new friends` type. Set the post's audience explicitly when the test
  needs the recipient to see it.
- `create_post(world:, type_name: "journal entry", body: "hello world", **attributes)`
  — creates a post using the world's post type with the given name, forwarding
  additional attributes to `world.posts.create!`.

### Sign-in

- **Integration tests** — `sign_in_as(user)` from `SessionTestHelper`. Creates a
  `Session` directly (with a verified `PhoneNumberVerificationRequest` from
  `PhoneNumberVerificationRequest.create_test_mock_for!`) and sets the signed
  `session_id` cookie.
- **System tests** — `sign_in_as(user)` from `SystemSessionTestHelper`. Visits
  `GET /test/sign_in/:user_id`, a test-env-only backdoor mounted in
  `config/routes.rb` and served by `TestsController`. The browser gets a real
  `Set-Cookie` via the regular `Authentication` concern — no driver-level cookie
  injection.
  - **Exception:** for tests that exercise onboarding itself (sign in → verify
    code → create account), drive the real forms via Capybara instead of using
    the backdoor.

### Phone-number verification

- `PhoneNumberVerificationRequest.create_test_mock_for!(user, verified: false)`
  — a low-level model factory for setting up a pending (or verified) request
  without touching the controller. Use when the verify endpoint is the subject
  under test and you want to skip past create.
- When verification is incidental to the case, start with the closest
  prerequisite the test needs. The registration requests begin with an issued
  code and submit it through the verify endpoint to obtain real registration
  proof without a Turnstile call.

## External dependencies

- **Cloudflare Turnstile** — `PhoneNumberVerificationRequestsController#create`
  verifies a Turnstile token in every environment. The initializer selects
  Cloudflare's always-passes test keys outside production. The client calls
  Cloudflare's verification endpoint, so tests that create a verification
  request over HTTP need network access.
- **SMS (Telnyx)** — not sent in test; `perform_deliveries` is production-only.
  Read `verification_code` straight off the request record.

## Sorbet conventions

Test helpers are mixed into Rails' test classes via `ActiveSupport.on_load(...)`
hooks at the bottom of each helper file (the Rails 8 generator idiom — see
`test/test_helpers/session_test_helper.rb`). These hooks don't fire during
Sorbet typecheck, so the inclusions are invisible unless mirrored in an RBI
shim. We mirror them in `sorbet/rbi/shims/application.rbi` under a "Test
Helpers" section.

- **Method sigs** live on the helper module in `test/test_helpers/*.rb` (the
  `# typed: true` source file).
- **Inclusions** (`include FooTestHelper`) live in the shim, inside the test
  class re-open the runtime hook targets.

**Adding a new helper:**

1. Create `test/test_helpers/foo_test_helper.rb` with `extend T::Sig` and
   `sig`'d methods.
2. End the file with the matching load hook:
   ```ruby
   ActiveSupport.on_load(:action_dispatch_integration_test) do
     include FooTestHelper
   end
   ```
3. Add `include FooTestHelper` to the corresponding class re-open in
   `sorbet/rbi/shims/application.rbi`.

URL helpers (`*_path`/`*_url`) inside `ActionDispatch::IntegrationTest` are
provided by Tapioca's DSL RBI generation (`bin/tapioca dsl`) — don't shim them
manually. System tests are a different case; see the shim file for the specific
include needed.

## Next effort (not yet covered)

Native push notification delivery is intentionally untested for now — it needs
careful mocking of the push services. Pick this up as a dedicated follow-up.

## Native notification test server

Run `mise run setup:tailscale` in both checkouts to configure the same private
`DEV_HOST`. Keep Tailscale Funnel off and limit HTTPS access to trusted test
users and devices. The test environment exposes an authentication bypass.

Stop `mise run dev` before starting `mise native-test-server`. Both use the
Mac’s private HTTPS port 443 and forward it to Rails on localhost port 3000.
Start your Podman machine first. The test server starts PostgreSQL, builds the
web assets, recreates `smallerworld_native_test` with fresh fixtures, and resets
native uploads and fixture files under `tmp/native_storage`. Overmind manages
PostgreSQL, Rails, and the Tailscale tunnel. The native database and files are
available for inspection after shutdown and reset on the next launch.

The Rails suite uses its own database and storage. For concurrent runs, start
PostgreSQL independently with `bin/postgres` before launching the native server
so stopping the native server leaves PostgreSQL running for the suite.

Run `mise run test:ui` from the iOS checkout with a physical iPhone connected
and notification banners enabled. The runner automatically selects a sole
connected physical iPhone. If multiple iPhones are connected, set `IOS_DEVICE`
to an exact device name or hardware UDID, either for the command or in the iOS
checkout’s gitignored `mise.local.toml` under `[env]`. Each run requests a fresh
fixture over HTTPS. Stop the test server with Ctrl-C before restarting
`mise run dev`.
