---
name: import-shadcn-component
description: Import shadcn/ui components into Rails Phlex and Tailwind CSS, or sync an existing port with its generated TSX.
---

# Import a shadcn component

## Trace the source

1. Check `components.json` for the configured style, primitive library, and icons. Use the generated snapshot in `app/components/shadcn/`. Fetch a missing component or a requested refresh with `mise x -- bunx shadcn@latest add <name>`. Follow local imports through shared variants and defaults.
2. Trace the closest existing port from TSX to Phlex to CSS. Read `app/components/base.rb` for attribute merging and `docs/design.md` for project conventions. For a sync, compare each changed upstream slot, utility, and default with the current port and preserve intentional local customizations.

## Resolve interactive behavior before implementation

For interactive primitives, consult the matching shadcn docs and the installed primitive source. Render representative states to inspect the actual tag, ARIA, presence attributes, and form participation. Use the source to trace keyboard and focus changes that static markup cannot show.

Identify what native HTML already handles. Check the [Tailwind Plus Elements inventory](references/tailwind-plus-elements.md) for remaining behavior. Register custom elements with Phlex when needed. For custom Stimulus behavior, check the official docs, register the controller in `app/javascript/controllers/index.ts`, type targets and values, and use `this.dispatch()` for custom events.

Before implementing a JS-heavy port, show Kai the proposed Phlex call sites, who owns each changing state, and any observable difference from upstream. For independently callable primitives or groups with keyboard navigation, see the [toggle group example](references/toggle-group.md).

## Port markup and styles

- Use `root_element` and `mix` to preserve caller attributes. Carry over semantic tags, slots, named group markers, and resolved variant and size. Use a slot helper for presentational children. Give interactive children the API agreed above. Follow `Components::Input` for Rails field binding when the component is a form input.
- Put imported primitives in `@layer base-components` in a pluralized stylesheet. Import it explicitly in `application.css`. Use semantic classes as primary selectors and data attributes for variants. Check every slot name for Tailwind utility collisions. Scope colliding selectors to the component with a low-specificity wrapper, then inspect the compiled CSS for rules that could reach unrelated elements.
- Under `/* Base styles */`, copy the generated TSX utilities into `@apply` rules by slot and variant. Keep marker classes such as `group/toggle` in markup. Under `/* Customizations */`, explain why each local adaptation is needed. On sync, review those adaptations against the new snapshot.

## Verify the port

Render through the public Phlex API with defaults and caller overrides. Check the emitted elements and state attributes against the selectors, then build the application stylesheet. For interactive ports, exercise activation, focus, disabled behavior, and the styled result in a browser. Check RTL and Turbo reconnection when the component depends on direction or client state. Follow the repository’s RBI regeneration and typecheck instructions. Report which checks ran and what remains unverified.
