# Dropdown menu parity with shadcn/ui

**Keep Elements for flat action menus.** The current component can already
reproduce shadcn’s basic, icon, destructive, and avatar-trigger examples. The
next useful additions are accessible group names, semantic separators, shortcut
hints, and logical spacing for RTL. The first expensive addition is a genuine
checkbox or radio item. Elements owns both the role of each row and the list
used for keyboard navigation. A nested menu introduces a second problem: two
menus must agree on who owns focus and dismissal.
[shadcn examples](https://ui.shadcn.com/docs/components/base/dropdown-menu) ·
[local base-luma snapshot](../app/components/shadcn/dropdown-menu.tsx)

## What already works

| Capability              | What the app has                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Triggers and actions    | Button and button-backed badge triggers accept content and attributes. An avatar can go inside the existing button with an accessible name. Links navigate, buttons run Stimulus actions or submit a form, and rows accept icons, inset spacing, and destructive styling. The post card already combines an icon trigger with a destructive link. [Root](../app/components/dropdown_menu.rb) · [items](../app/components/dropdown_menu/content.rb) · [post card](../app/components/post_card.rb)                                                                                                                         |
| Keyboard and pointer    | Elements supplies Up/Down, Home/End, Page Up/Down, prefix typeahead, pointer highlighting, Enter/Space item activation, and Escape with focus return. Arrows stop at the ends. Disabled rows already have an ARIA state, styling, and a click guard. They can still receive keyboard focus. Preserve the distinction between focusing and activating a disabled action. [Elements 1.0.22 runtime](https://unpkg.com/@tailwindplus/elements@1.0.22/dist/index.js) · [item markup](../app/components/dropdown_menu/content.rb)                                                                                             |
| Placement and lifecycle | The popup uses the browser’s top layer. Elements handles anchoring, collision adjustment, outside dismissal, and trigger width. Phlex exposes the anchor, strategy, and initial open state. Stimulus closes the popup before Turbo caches the page and waits for exit motion before visiting a link. A React-style portal adds little to these uses. [Elements API snapshot](../.agents/skills/import-shadcn-component/references/tailwind-plus-elements.md#dropdown-menu) · [stylesheet](../app/assets/stylesheets/dropdown_menus.css) · [Turbo integration](../app/javascript/controllers/dropdown_menu_controller.ts) |

## Straightforward additions

| Feature                     | Smallest useful change                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Named groups and separators | Today all three helpers emit plain divs. Give the group `role="group"`, connect a visible label by ID with `aria-labelledby`, and give the divider `role="separator"`. Keep labels and separators unfocusable. Existing unnamed groups can keep their current call shape. The key-type editor already uses a group. [Content helpers](../app/components/dropdown_menu/content.rb) · [key-type menu](../app/components/world_key_grant_form.rb) · [Base UI group labels](https://base-ui.com/react/components/menu#group-labels) |
| Shortcut hints              | Add the snapshot’s trailing span and style it with logical auto margin and the existing item focus color. Keep the command name first because Elements searches the row’s text. This reproduces the shadcn Shortcuts example. Actual key bindings belong to the command that implements them. [Shortcut implementation](../app/components/shadcn/dropdown-menu.tsx) · [shadcn Shortcuts](https://ui.shadcn.com/docs/components/base/dropdown-menu#shortcuts)                                                                    |
| Flat-menu RTL               | Replace physical inset padding with inline-start padding, and put trailing hints at inline-end. Exercise a start- and end-aligned menu in an RTL container. The existing button accepts rich content for an avatar or icon; give icon-only triggers an explicit name, including the post-card actions button. [Local CSS](../app/assets/stylesheets/dropdown_menus.css) · [post-card trigger](../app/components/post_card.rb)                                                                                                   |
| Position offsets            | Use the existing `--anchor-gap` for distance from the trigger and `--anchor-offset` for a cross-axis nudge. Both can be set on content today. Document a call-site example before adding Ruby keywords. The app already uses the runtime’s `--button-width`. [Elements API snapshot](../.agents/skills/import-shadcn-component/references/tailwind-plus-elements.md#dropdown-menu) · [local defaults](../app/assets/stylesheets/dropdown_menus.css)                                                                             |

## Feasible with a bounded change

**Keep an action menu open after selection.** The header already attaches
`preventAutoClose` to its sign-out submit button. A per-button option could make
this reusable, but the current handler calls `stopImmediatePropagation()`.
Elements attaches its close listener directly to each item, so a delegated
handler on the popup runs too late, and a capture handler can suppress the
caller’s own action. Scope the first version to a concrete button use. Verify
pointer and keyboard activation each run its action once, preserve the form’s
default submission, and leave focus in the open menu. Links have a separate
Turbo visit path. [Header action](../app/components/app_header.rb) ·
[controller](../app/javascript/controllers/dropdown_menu_controller.ts) ·
[Elements runtime](https://unpkg.com/@tailwindplus/elements@1.0.22/dist/index.js)

**Show the current choice in an ordinary action menu.** Rails can render a check
icon and accessible “current” text beside an action that changes a preference.
This makes sense when selecting the action submits or navigates and the server
owns the updated value. The reply-platform picker already writes a field and
submits. For a form whose purpose is selecting one value, the app also has a
Select component. Neither approach supplies shadcn’s interactive radio-group
semantics inside a mixed menu.
[Reply form](../app/components/reply_initiation_form.rb) ·
[selection handler](../app/javascript/controllers/messaging_platform_dropdown_controller.ts)
· [Select](../app/components/select.rb)

**Long menus and motion.** A viewport-relative maximum height is a modest CSS
improvement for a long list such as world key types. Exact space on the chosen
side, a transform origin at the trigger, and slide direction after a collision
flip require resolved geometry. Elements uses that geometry internally without
publishing the Base UI variables or a final-side attribute. Keep the existing
scale/fade unless a specific layout needs more.
[Key-type list](../app/components/world_key_grant_form.rb) ·
[local CSS and omitted upstream utilities](../app/assets/stylesheets/dropdown_menus.css)
· [Base UI positioner](https://base-ui.com/react/components/menu#positioner)

## Features that require heavier workarounds

**Checkboxes and radio groups, with or without icons.** In a headless Chrome
fixture using the installed Elements 1.0.22, a button authored with
`role="menuitemcheckbox"` and `aria-checked="true"` mounted as `role="menuitem"`
with `tabindex="-1"`. After restoring the checkbox role, the inactive button
disappeared from the menu’s own `getItems()` result. The selector includes
focusable descendants and explicit ordinary menu items. The same selector
excludes an inactive radio-role button. Nesting a focusable input adds another
candidate for Elements to manage.
[Pinned implementation](https://unpkg.com/@tailwindplus/elements@1.0.22/dist/index.js)

A faithful implementation needs one owner for item discovery and focus that
preserves checked roles. It also needs to synchronize the indicator and
`aria-checked`, enforce exclusivity within each radio group, and honor the
intended close-on-selection behavior. Icons add no meaningful difficulty. I’d
defer this until a screen needs persistent choices mixed with commands, then
prototype the full keyboard path and screen-reader announcement before
committing to a provider adaptation.
[shadcn checked rows](../app/components/shadcn/dropdown-menu.tsx) ·
[Base UI checkbox and radio behavior](https://base-ui.com/react/components/menu)

**Submenus and the full Complex example.** Elements queries descendants and
observes changes throughout the menu subtree. Nesting another dropdown exposes
the child’s trigger and items to the parent. Moving the child elsewhere avoids
that overlap but makes interacting with it look like an outside interaction to
the parent. A complete port must coordinate parent/child dismissal, directional
keys in both writing directions, Escape returning to the invoking row, pointer
travel between panels, touch activation, and child placement near viewport
edges. The groups and icons in Complex are already within reach. I’d keep
secondary actions in a flat group until there’s a workflow that benefits from a
second panel.
[Elements runtime](https://unpkg.com/@tailwindplus/elements@1.0.22/dist/index.js)
·
[shadcn Submenu and Complex](https://ui.shadcn.com/docs/components/base/dropdown-menu#submenu)

**Detached or multiple triggers.** Base UI supports these beyond shadcn’s main
examples. Elements picks the first descendant button and uses it for focus
return, sizing, and positioning. Opening a popup programmatically is already
possible. Switching its active anchor and focus-return target between
independent buttons would require a different trigger relationship. Current
callers each have one trigger.
[Base UI multiple triggers](https://base-ui.com/react/components/menu#multiple-triggers)
· [Phlex trigger API](../app/components/dropdown_menu.rb)

Reviewed December 4, 2026 against the working tree, the Base UI edition of
shadcn, and the installed Elements package. The checkbox role and item-discovery
result were verified in isolated Chrome. The remaining assessments come from
source inspection. Full Rails/Turbo flows, RTL placement, touch, and assistive
technology were not exercised.
