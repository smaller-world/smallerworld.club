# AGENTS.md

A Rails 8 app: Phlex views/components, Tailwind v4, Hotwire (+ a Hotwire Native
iOS shell), Sorbet, Action Policy, Minitest.

## Explaining things to Kai

Use the [caveman skill](/Users/kai/.agents/skills/caveman/SKILL.md) by default
when explaining something to Kai. Lead with the answer, keep the technical
facts, and use concrete examples. When comparing options, use the same scenario
to show what happens under each option.

## Docs

- [CONTEXT.md](CONTEXT.md) — domain glossary. Read before naming anything.
- [docs/design.md](docs/design.md) — the visual language. Read before writing
  UI.
- **Testing** — read [docs/testing.md](docs/testing.md) before proposing,
  writing, or reviewing tests. Get Kai's approval for each proposed test before
  writing it.
- **Post access** — read [docs/post-access.md](docs/post-access.md) when
  changing post visibility, copied links, or key revocation.
- **Admin** — for admin or Mission Control changes, read the
  [admin access ADR](docs/adr/0002-separate-admin-policy-namespace.md).
- [docs/adr/](docs/adr/) — decisions and why they were made.
- **Transparent video** — for luma-keying or encoding web backgrounds, read
  [docs/transparent-background-video.md](docs/transparent-background-video.md).

## Agent skills

### Issue tracker

GitHub Issues via `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

Use the five default labels. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `CONTEXT.md` and `docs/adr/`. See `docs/agents/domain.md`.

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

For failed Rails commands, use the first actionable error to choose the retry.
If local PostgreSQL access fails with a sandbox permission error, retry the same
command once with escalation to distinguish a sandbox denial from a stopped
service. If Podman or PostgreSQL is stopped, ask Kai to start it and wait. Start
it yourself only when Kai explicitly asks for the current task, using
`bin/postgres` in a background session for PostgreSQL.

## Code style

Match the surrounding file. A few things that aren't obvious from reading it:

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

## General best practices

### SESSION.md

While working, if you come across any bugs, missing features, or other oddities
about the implementation, structure, or workflow, **add a concise description of
them to SESSION.md** to defer solving such incidental tasks until later. You do
not need to fix them all straight away unless they block your progress; writing
them down is often sufficient. **Do not write your accomplishments into this
file.**

Before committing, make sure that outstanding items in SESSION.md are brought up
to the user, and addressed either in a fast-follow or by adding them to the
issue tracker.
