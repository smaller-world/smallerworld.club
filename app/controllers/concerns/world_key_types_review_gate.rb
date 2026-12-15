# typed: strict
# frozen_string_literal: true

module WorldKeyTypesReviewGate
  extend ActiveSupport::Concern
  extend T::Sig
  extend T::Helpers

  requires_ancestor { ActionController::Base }

  class_methods do
    extend T::Sig
    extend T::Helpers

    requires_ancestor { T.class_of(ActionController::Base) }

    # == Macros ==

    # The resolver must authorize the action's target before returning its world.
    sig { params(only: T.any(Symbol, T::Array[Symbol]), world: Symbol).void }
    def require_world_key_types_review(only:, world:)
      before_action(only:) do
        T.bind(self, ApplicationController)
        redirect_for_pending_key_types_review(send(world))
      end
    end
  end

  private

  # == Callbacks ==

  sig { params(world: World).void }
  def redirect_for_pending_key_types_review(world)
    return unless world.owner_id == Current.user&.id && world.key_types_review_pending?

    redirect_to(world, status: request.get? || request.head? ? :found : :see_other)
  end
end
