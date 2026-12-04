# typed: strict
# frozen_string_literal: true

class Components::Form
  class PhoneNumber < Input
    # == Template ==

    sig { override(allow_incompatible: true).void }
    def view_template
      Components::PhoneNumberInput(**attributes)
    end
  end
end
