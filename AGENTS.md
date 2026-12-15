# AGENTS.md

A Rails 8 app: Phlex views/components, Tailwind v4, Hotwire (+ a Hotwire Native
iOS shell), Sorbet, Action Policy, Minitest.

## Explaining things to Kai

Lead with the answer. Keep explanations concise, preserve technical details, and
use concrete examples. Compare options using the same scenario.

## Docs

- **Formatting** — after creating or editing Markdown, run
  `bunx prettier --write` on each changed `.md` file.
- **Naming** — read the [domain glossary](CONTEXT.md) before naming anything.
- **UI** — read the [design guide](docs/design.md) before writing UI.
- **Testing** — read [docs/testing.md](docs/testing.md) before proposing,
  writing, or reviewing tests. Get Kai's approval for each proposed test before
  writing it.
- **Post access** — read [docs/post-access.md](docs/post-access.md) when
  changing post visibility, copied links, or key revocation.
- **Admin** — for admin or Mission Control changes, read the
  [admin access ADR](docs/adr/0002-separate-admin-policy-namespace.md).
- **Issues** — use GitHub Issues via `gh` and the five default triage labels.
  See the [issue tracker](docs/agents/issue-tracker.md) and
  [triage labels](docs/agents/triage-labels.md) guides.
- **Domain docs** — this app has one domain context, documented in `CONTEXT.md`
  and `docs/adr/`. See the [domain guide](docs/agents/domain.md).

## Commands

```sh
mise run test          # unit + integration
mise run test:system   # browser (Capybara + Playwright)
bundle exec srb tc     # typecheck
bundle exec rubocop -a # lint
```

Before typechecking and finishing a change, regenerate the affected RBIs:

- `Gemfile` or `Gemfile.lock` changed: run `mise run tapioca:gem`.
- Active Job, Active Record, Active Model, or Action Controller classes added,
  changed, or removed, or schema/routes changed: run `mise run tapioca:dsl`.
- For any change in `app/components/`, run `mise run tapioca:dsl` to regenerate
  `Phlex::Kit` helpers.

Review the generated diff and include the RBI changes with the source changes.

In a sandbox, typecheck with `bundle exec srb tc --cache-dir=` to keep the
repo's Sorbet config and disable its writable cache.

In a sandbox, use `sandbox_permissions: "require_escalated"` for commands that
need local PostgreSQL, including Rails tests. Request it on the first run when
the dependency is known, or retry once if the sandbox blocks the connection.

If Podman or PostgreSQL is stopped, ask Kai to start it and wait. Start it
yourself only when Kai explicitly asks for the current task, using
`bin/postgres` in a background session for PostgreSQL.

## Code style

Prefer simple, maintainable changes that fit the surrounding code. Avoid
unrequested features and speculative abstractions.

**Prefer binding a nilable in the condition over `T.must`.** It's a stricter
check and it narrows the type for Sorbet:

```ruby
# good
if @report.resolved? && (resolution = @report.resolution)
  resolution.text
end

# avoid
if @report.resolved?
  T.must(@report.resolution).text
end
```

**Beware `where.not` on a nullable column.** It compiles to `col != 'x'`, which
is `NULL` — and therefore false — for rows where the column is null, silently
dropping them. Match null explicitly: `where(col: [nil, "y"])`.

**Section headers** (`# == Associations ==`, `# == Helpers ==`) organize models,
controllers and components. Keep to the order already in the file.

**UI copy is all lowercase**, always. See [docs/design.md](docs/design.md).
