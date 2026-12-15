# typed: true
# frozen_string_literal: true

class PostDraftsController < ApplicationController
  # == Configuration ==

  require_world_key_types_review only: :restore, world: :authorized_draft_world

  # == Actions ==

  # POST /worlds/:world_id/post_draft/restore
  def restore
    respond_to do |format|
      format.turbo_stream do
        world = find_world
        post_params = params.expect(post: [
          :type_id,
          :emoji,
          :title,
          :body,
          :notify_by_default,
          images: [],
          visible_to_key_type_ids: [],
          visible_to_user_ids: [],
          hidden_from_user_ids: [],
          user_ids_to_notify: [],
        ])
        post = world.posts.build(**post_params)
        render turbo_stream: replace_post_form(post:)
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(World) }
  def authorized_draft_world
    world = find_world
    authorize!(world, to: :manage?)
    world
  end

  sig { returns(World) }
  def find_world
    @world ||= T.let(World.friendly.find(params.fetch(:world_id)), T.nilable(World))
  end

  sig { params(post: Post).returns(ActiveSupport::SafeBuffer) }
  def replace_post_form(post:)
    turbo_stream.replace(
      :post_form,
      renderable: Components::PostForm.new(post:),
    )
  end

  # == Callbacks ==
  sig { params(error: ActionPolicy::Unauthorized).void }
  def head_unauthorized(error)
    head(:unauthorized)
  end
end
