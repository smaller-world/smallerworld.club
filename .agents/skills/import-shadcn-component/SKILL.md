---
name: import-shadcn-component
description: Import shadcn/ui components into Rails Phlex and Tailwind CSS, sync an existing port, and recreate its shadcn docs as working Phlex examples.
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
- Ask Kai before applying a visual customization. Describe what would look different and wait for approval while continuing the parts that preserve the upstream design. Make functional adaptations needed to preserve behavior or accessibility with the local markup, such as mapping a state selector to a native attribute. If upstream styling would hide the only visible keyboard focus indicator, retain native focus and ask before adding a custom treatment.
- Copy the snapshot's utilities into `@apply` by slot and variant, preserving its design tokens, including color, opacity, spacing, radius, and motion. Keep marker classes such as `group/toggle` in markup. For each utility you replace or omit, leave its exact spelling in a commented-out `@apply` with the reason.
- Put `/* Base styles */` and, where needed, `/* Customizations */` inside each selector they describe, including nested selectors. Keep the commented-out upstream rules under Base styles and their local replacements under Customizations. See the [toggle group example](references/toggle-group.md) for an RTL substitution.

## Recreate the component docs

Open the official component page for the configured primitive library (for Base UI, `https://ui.shadcn.com/docs/components/base/<name>`). Read the demo implementations in shadcn-ui/ui under `apps/v4/examples/base/`. The page gives the section order and copy. The TSX gives the icons, variants, sizes, initial state, accessible names, styling and layout.

Use `app/views/ui_docs/alert.rb` as a worked example. Inherit from `Views::UiDocs::Base`. Wire the page into the UI docs controller and index. Mirror the lead demo and component-specific examples, including RTL when present. Omit Installation. Keep the scenarios and wording, lowercase the UI copy, and translate React imports, props and composition into callable Phlex usage.

Include an API reference when the Phlex port exposes component-specific options, slots, or methods. Use `api_entry` to document the Ruby API and verify accepted values and defaults against the local implementation. Omit the section when there is no component-specific Ruby API to document.

Use the shared layout, section, snippet, example, RTL and preview helpers. Write preview bodies as multiline blocks with the actual public component calls. The base view displays that block as Ruby source. Add shared presentation helpers to the base view as needed. Render the page via its route, expand the code, and compare each demo with the upstream source. Check standalone Usage snippets separately: Rails renders a snippet as text even when its Ruby is invalid. For a no-argument Kit call with a block, write `Components::Toggle() { "toggle" }`. If a demo exposes a port mismatch, identify the missing behavior and verify or report it before calling the port complete.

## Verify the port

Compare the final stylesheet and markup with the TSX snapshot slot by slot, including shared variants. Account for every upstream utility in CSS, in a commented-out rule, or as a markup marker. Check that each visual customization has Kai's approval.

Render through the public Phlex API with defaults and caller overrides. Check the emitted elements and state attributes against the selectors, then build the application stylesheet. For interactive ports, exercise activation, focus, disabled behavior, and the styled result in a browser. Check RTL and Turbo reconnection when the component depends on direction or client state. Follow the repository’s RBI regeneration and typecheck instructions. Report which checks ran and what remains unverified.
