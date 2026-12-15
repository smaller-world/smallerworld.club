# Superform and the world key types review

## What upstream intended

The
[0.7.0 README](https://github.com/rubymonolith/superform/blob/v0.7.0/README.md)
pitches reusable component forms across ERB, Haml and Phlex, concise HTML
inputs, deriving permitted fields from form classes, and Rails-style controller
save helpers. Its
[collection documentation](https://github.com/rubymonolith/superform/commit/3e79cddaa85d35ff95da23973db0029f1f2fe7f2)
uses account members as a possible Active Record `has_many`. It demonstrates
rendering each object’s fields. A field collection instead represents multiple
values of one field, such as permissions.

**Why the names differ.** In
[issue #24](https://github.com/rubymonolith/superform/issues/24#issuecomment-2033031331),
maintainer Brad Gessler said he generally avoids Rails nested attributes. He
[identified the missing mapping](https://github.com/rubymonolith/superform/issues/24#issuecomment-2521115630)
and proposed a mapper that could handle multiple object types and detect when
Rails needs an `_attributes` suffix. He later
[confirmed the feature was unimplemented and welcomed a PR](https://github.com/rubymonolith/superform/issues/24#issuecomment-3387236756).
I found no explanation of why he avoids nested attributes or evidence of a
deliberate decision to exclude them. Generic object mapping helps explain the
current behavior, but that causal explanation is an inference.

**The published workaround.** Contributor Nolan Tait
[renames the collection in a controller or service](https://github.com/rubymonolith/superform/issues/24#issuecomment-2348378683)
before passing attributes to Active Record. His example creates a list. It omits
the IDs required for editing existing rows and uses broad `permit!`. He
[clarified](https://github.com/rubymonolith/superform/issues/24#issuecomment-2349887866)
that he uses dry-schema for the transformation outside Superform’s parameter
helpers. I found no maintainer recipe for updating existing children through the
parent in the README, examples,
[discussions](https://github.com/rubymonolith/superform/discussions), or issues.
[Issue #48](https://github.com/rubymonolith/superform/issues/48) asks about
adding new rows dynamically and has no answer.

**Version check.** [RubyGems](https://rubygems.org/gems/superform) reports
0.7.0. The
[only change on main after the tag](https://github.com/rubymonolith/superform/compare/v0.7.0...main)
updates Gemfile.lock. There is no newer upstream API to adopt.

### Why Superform’s own assignment does not close the gap

The
[bundled examples](https://github.com/rubymonolith/superform/tree/v0.7.0/examples)
illustrate controls. The
[controller helpers](https://github.com/rubymonolith/superform/blob/v0.7.0/lib/superform/rails/strong_parameters.rb)
render a form to register fields, call `form.assign` with the root parameters
and return the model from `permit`. The save helpers then call the model's save
methods. This app uses explicit controller parameters for the review.

[Namespace assignment](https://github.com/rubymonolith/superform/blob/v0.7.0/lib/superform/namespace.rb)
walks registered children.
[Collection assignment](https://github.com/rubymonolith/superform/blob/v0.7.0/lib/superform/namespace_collection.rb)
zips enumerated namespaces with an expected array by position. The indexed
request hash is a different shape. Even with an array, the enumerator builds
fresh namespaces on each pass. Fields registered only inside the rendering
`.each` block are absent on the next pass. A block passed directly to
`collection(:keys) { |row| row.field(:type_id) }` is replayed when building
namespaces.
[Field assignment](https://github.com/rubymonolith/superform/blob/v0.7.0/lib/superform/field.rb)
calls available setters, so an ID field can be written like any other value. It
is not a lookup. Serializing the collection produces an array under the literal
key. None of these steps invokes `keys_attributes=` for `collection(:keys)`. Do
not rely on row order for existing-record identity.

## What matters on codex/key-types-update

**Keep Superform for the existing component library. Prefer Rails builders from
Phlex for new parent edits that use nested attributes.** For this review alone,
the existing adapter is reasonable. If simplifying it now, use Rails for the
review and keep the domain operation intact. There is only one `form.collection`
call in the app snapshot, so this friction is weak evidence for a wholesale
rewrite.

### One friend, two field names

Both forms bind [WorldKeyTypesReview](../app/models/world_key_types_review.rb).
Its `keys` reader delegates to the world. Its `keys_attributes` reader returns
submitted hashes, initially empty. Switching Superform to
`collection(:keys_attributes)` would enumerate that hash instead of the friends'
keys. The
[DOM implementation](https://github.com/rubymonolith/superform/blob/v0.7.0/lib/superform/dom.rb)
uses the namespace keys literally. The older comment about empty brackets is
misleading for object collections.

| Builder   | First radio group                                     | Existing record identity                                        |
| --------- | ----------------------------------------------------- | --------------------------------------------------------------- |
| Superform | `world_key_types_review[keys][0][type_id]`            | Explicit hidden `[keys][0][id]`                                 |
| Rails     | `world_key_types_review[keys_attributes][0][type_id]` | Automatic hidden `[keys_attributes][0][id]` for a persisted key |

The index groups inputs. The ID selects the record.
[Rails 8.1's builder](https://github.com/rails/rails/blob/v8.1.4.1/actionview/lib/action_view/helpers/form_helper.rb#L2704-L2749)
checks whether the bound object responds to `keys_attributes=`. The review's
ordinary accessor qualifies. Rails reads `keys` and appends a hidden ID unless
disabled or already emitted.
[Active Record](https://api.rubyonrails.org/classes/ActiveRecord/NestedAttributes/ClassMethods.html)
handles a separate step. On [World](../app/models/world.rb),
`accepts_nested_attributes_for :keys` defines the writer that matches IDs within
the association. A missing ID normally requests a new record. This review
requires IDs.

The [controller](../app/controllers/world_key_types_reviews_controller.rb)
authorizes the world, permits `keys`, renames it and converts arrays to indexed
hashes. With Rails, permit
`keys_attributes: [[:id, :type_id, :preserve_historical_access]]` under the same
root alongside the sharing flag. Drop the rename. Keep array normalization if
supporting arrays, since the review calls `.values` even though Active Record
itself accepts both shapes. Keep the review's validation, selected values on
redisplay, and errors on `:base` and `:keys_attributes`. Both flows still call
`world.complete_key_types_review(review)` for locking, the pending check, key
updates, completion timestamp and optional past-post update. A generic save
would bypass that workflow.

### Same nested edit

These are abbreviated Phlex sketches of the
[dialog](../app/components/world_key_types_review_dialog.rb), omitting styling,
the sharing switch, error markup and submit button. Both use
`key_types = @review.world.key_types.alphabetical.to_a` and preserve the
submitted choice after a failed save.

```ruby
Components::Form(@review, action: world_key_types_review_path(@review.world), method: :put) do |form|
  form.collection(:keys).each do |row|
    key = T.cast(row.object, WorldKey)
    selected = @review.selected_type_id_for(key)
    row.Field(:id).hidden
    row.Field(:preserve_historical_access).hidden(value: "1")
    fieldset do
      legend { key.recipient!.name }
      row.Field(:type_id).radios(key_types) do |choice|
        choice.label do
          choice.input(checked: selected == choice.item.id, required: true)
          plain(choice.item.name)
        end
      end
    end
  end
end
```

```ruby
# Include Phlex::Rails::Helpers::FormWith in the component.
form_with(model: @review, url: world_key_types_review_path(@review.world), method: :put) do |form|
  form.fields_for(:keys) do |row|
    key = T.cast(row.object, WorldKey)
    selected = @review.selected_type_id_for(key)
    row.hidden_field(:preserve_historical_access, value: "1")
    fieldset do
      legend { key.recipient!.name }
      key_types.each do |type|
        label do
          row.radio_button(:type_id, type.id, checked: selected == type.id, required: true)
          plain(type.name)
        end
      end
    end
  end
end
```

### Cost in this app

- **Existing controls.** [Account](../app/components/account_form.rb) uses
  wrapped text fields. [Post](../app/components/post_form.rb) uses Lexxy, Uppy,
  emoji, audience checkboxes, a switch and error tooltips.
  [Filters](../app/components/world_post_filters_form.rb) use radios and a
  checkbox. [Components::Form](../app/components/form.rb) binds labels, invalid
  state and messages to Superform fields. Rails can supply names, values and
  IDs, but matching these widgets requires adapting their field dependencies.
  The [grant](../app/components/world_key_grant_form.rb) already handles an
  [ActiveModel object](../app/models/world_key_grant.rb) with custom radios and
  field errors. Keep it.
- **Rails in Phlex.** [World keys](../app/views/world_keys/show.rb) and
  [contact requests](../app/views/contact_requests/new.rb) already use
  `form_with`. The
  [Phlex builder](https://github.com/phlex-ruby/phlex-rails/blob/main/lib/phlex/rails/builder.rb)
  wraps yielded builders and emits safe HTML. Use existing Phlex layout
  components and render review errors explicitly. Rails handles the nested names
  and IDs, but cannot infer the review's submitted choices from reloaded keys.
- **Sorbet.** [Typed radios](../app/components/form/radios.rb) preserve the
  choice item type. The dialog still casts the namespace object. The
  [Rails builder shim](../sorbet/rbi/shims/phlex_rails_form_builder.rbi) lists
  methods including `fields_for` without specifying the child model type. Budget
  for narrowing and signatures with either approach.
- **Turbo.** Both produce HTML forms. Preserve the dialog's PUT route, 303
  redirect, 422 redisplay and any frame or Stimulus attributes. The shared
  wrapper also provides optional haptics on `turbo:submit-end`. Rails forms need
  those hooks wherever used. See
  [Turbo's form handling](https://turbo.hotwired.dev/handbook/drive#form-submissions).
- **Simple Form.** Its
  [association helpers, wrappers and error components](https://github.com/heartcombo/simple_form#simple-form)
  are useful for conventional inputs. Its
  [builder](https://github.com/heartcombo/simple_form/blob/main/lib/simple_form/form_builder.rb)
  inherits Rails behavior. Editing each key still needs nested fields, and the
  review has no Active Record reflection of its own. Adding a Phlex integration
  and matching our controls would buy little over Rails here.

Revisit a shared Rails builder if multiple parent edits need the same custom
controls. For now, keep the split at the form boundary. No application code or
tests were changed or run for this comparison.
