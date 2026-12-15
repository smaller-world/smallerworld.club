# typed: strict
# frozen_string_literal: true

class WorldKeyTypesReviewsController < ApplicationController
  # == Actions ==

  sig { void }
  def update
    world = find_world
    authorize!(world, to: :manage?)
    respond_to do |format|
      format.turbo_stream do
        review_params = params.expect(world_key_types_review: [
          :share_past_posts_with_all_key_types,
          keys_attributes: [ [ :id, :type_id, :preserve_historical_access ] ],
        ]).to_h
        review = WorldKeyTypesReview.new(review_params, world:)
        if world.complete_key_types_review(review)
          redirect_to(world, status: :see_other)
        else
          render(
            turbo_stream: turbo_stream.replace(
              "world_key_types_review_form",
              renderable: Components::WorldKeyTypesReviewForm.new(review:),
            ),
            status: :unprocessable_content,
          )
        end
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(World) }
  def find_world
    World.friendly.find(params.fetch(:world_id))
  end
end
