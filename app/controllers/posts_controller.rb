# typed: true
# frozen_string_literal: true

class PostsController < ApplicationController
  # == Configuration ==

  allow_unauthenticated_access only: :show
  skip_verify_authorized only: :show
  require_world_key_types_review only: [ :new, :create ], world: :authorized_posting_world
  require_world_key_types_review only: [ :edit, :update ], world: :authorized_post_world

  # == Actions ==

  # GET /worlds/:world_id/posts[?type_id=...][&favorited=1]
  def index
    current_user = Current.user!
    world = find_world
    authorize!(world, to: :show?)
    favorited = cast_boolean(params[:favorited])
    type_id = params[:type_id]
    post_type = if type_id.is_a?(String)
      authorized_scope(world.post_types).find_by(id: type_id)
    end
    posts_scope = begin
      scope = world.posts
      if post_type
        scope = scope.where(type: post_type)
      end
      if favorited
        scope = scope.favorited
      end
      authorized_scope(scope)
        .reverse_chronological
        .with_rich_text_body_and_embeds
        .with_attached_images
        .includes(:type, :world_owner)
    end
    pagy, posts = pagy(:countless, posts_scope, limit: 5)
    post_ids = posts.map(&:id)
    if current_user == world.owner!
      active_reports = Report
        .not_dismissed
        .where(reportable_type: "Post", reportable_id: post_ids)
        .select("DISTINCT ON (reportable_id) reports.*")
        .order(:reportable_id, created_at: :desc)
      active_reports_by_post_id = active_reports.index_by(&:reportable_id)
    else
      replied_post_ids = ReplyInitiation
        .where(post_id: post_ids, replier: current_user)
        .pluck("DISTINCT post_id")
        .to_set
    end
    respond_to do |format|
      if turbo_frame_request?
        format.html do
          render Views::Posts::Index.new(
            current_user:,
            world:,
            post_type:,
            favorited:,
            posts:,
            pagy:,
            replied_post_ids:,
            active_reports_by_post_id:,
          )
        end
      end
      format.turbo_stream do
        append_post_items = turbo_stream.append(
          "post_items",
          renderable: Components::WorldPostItems.new(
            current_user:,
            posts:,
            replied_post_ids:,
            active_reports_by_post_id:,
          ),
        )
        replace_next_page_control = turbo_stream.replace(
          "next_page_control",
          renderable: Components::WorldNextPageControl.new(world:, post_type:, favorited:, pagy:),
        )
        render turbo_stream: [ append_post_items, replace_next_page_control ]
      end
    end
  end

  # GET /posts/:id
  def show
    respond_to do |format|
      format.html do
        post = Post.includes(:reports, world: :owner).find(params.fetch(:id))
        render Views::Posts::Show.new(post:)
      end
    end
  end

  # GET /worlds/:world_id/posts/new?type_id=...
  def new
    respond_to do |format|
      format.html do
        world = find_world
        post_params = params.permit(:type_id)
        post = world.posts.build(**post_params)
        restore_draft = cast_boolean(params[:restore_draft])
        render Views::Posts::New.new(post:, restore_draft:)
      end
    end
  end

  # GET /posts/:id/edit
  def edit
    respond_to do |format|
      format.html do
        post = find_post
        render Views::Posts::Edit.new(post:)
      end
    end
  end

  # POST /worlds/:world_id/posts
  def create
    respond_to do |format|
      format.html do
        world = find_world
        post = world.posts.build(**post_params)
        if post.save
          refresh_or_redirect_to([ world, anchor: helpers.dom_id(post, :card) ])
        else
          render Views::Posts::New.new(post:), status: :unprocessable_content
        end
      end
    end
  end

  # PUT/PATCH /posts/:id
  def update
    respond_to do |format|
      format.html do
        post = find_post
        if post.update(post_params)
          world = post.world!
          refresh_or_redirect_to([ world, anchor: helpers.dom_id(post, :card) ])
        else
          render Views::Posts::Edit.new(post:), status: :unprocessable_content
        end
      end
    end
  end

  # POST /posts/:id/favorite
  def favorite
    respond_to do |format|
      format.turbo_stream do
        post = find_post
        authorize!(post)
        if post.favorite
          render turbo_stream: turbo_stream.replace(
            helpers.dom_id(post, :card),
            renderable: Components::PostCard.new(
              post:,
              replied: false,
            ),
          )
        else
          message = "failed to favorite post"
          description = post.errors.full_messages.first
          render(
            turbo_stream: append_toast(message, description:),
            status: :internal_server_error,
          )
        end
      end
    end
  end

  # POST /posts/:id/unfavorite
  def unfavorite
    respond_to do |format|
      format.turbo_stream do
        post = find_post
        authorize!(post)
        if post.unfavorite
          render turbo_stream: turbo_stream.replace(
            helpers.dom_id(post, :card),
            renderable: Components::PostCard.new(post:, replied: false),
          )
        else
          message = "failed to unfavorite post"
          description = post.errors.full_messages.first
          render(
            turbo_stream: append_toast(message, description:),
            status: :internal_server_error,
          )
        end
      end
    end
  end

  # DELETE /posts/:id
  def destroy
    respond_to do |format|
      format.html do
        post = find_post
        authorize!(post)
        world = post.world!
        post.destroy!
        refresh_or_redirect_to(world, status: :see_other)
      end
    end
  end

  private

  # == Helpers ==

  sig { returns(World) }
  def authorized_posting_world
    world = find_world
    authorize!(world, to: :post?)
    world
  end

  sig { returns(World) }
  def authorized_post_world
    post = find_post
    authorize!(post)
    post.world!
  end

  sig { returns(Post) }
  def find_post
    @post ||= T.let(Post.find(params.fetch(:id)), T.nilable(Post))
  end

  sig { returns(World) }
  def find_world
    @world ||= T.let(World.friendly.find(params.fetch(:world_id)), T.nilable(World))
  end

  sig { returns(ActionController::Parameters) }
  def post_params
    params.expect(post: [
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
  end
end
