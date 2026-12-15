# typed: strict
# frozen_string_literal: true

class Components::WorldKeyTypesReviewDialog < Components::Base
  # == Initialization ==

  sig { params(review: WorldKeyTypesReview, attributes: T.untyped).void }
  def initialize(review:, **attributes)
    super(**attributes)
    @review = review
  end

  # == Template ==

  sig { override.void }
  def view_template
    Components::Dialog(disable_dismissal: true, open: true, **@attributes) do |dialog|
      dialog.with_content do |content|
        content.header do |header|
          header.title do
            "introducing key types!"
          end
          header.description do
            "when i made smaller world, i had this cute idea of giving each of my friends a " \
              "key to my inner world."
          end
          header.description do
            "but as my world grew, i realized that (1) i actually have different types of " \
              "friends that i share different things with, and (2) i have perception anxiety :P"
          end
          header.description do
            "so to really share and be myself, i needed to be able to give different friends " \
            "different types of keys to my world. so that's why i made key types!*"
          end
          header.description(class: "text-xs") do
            "*also shoutout to isabel for giving me feedback telling me that she missed key types"
          end
        end

        Components::WorldKeyTypesReviewForm(review: @review)
      end
    end
  end
end
