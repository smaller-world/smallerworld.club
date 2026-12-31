# typed: strict
# frozen_string_literal: true

class Components::AppLayout < Components::Base
  include Phlex::Rails::Helpers::CSRFMetaTags
  include Phlex::Rails::Helpers::CSPMetaTag
  include Phlex::Rails::Helpers::StyleSheetLinkTag
  include Phlex::Rails::Helpers::JavaScriptIncludeTag
  include Phlex::Rails::Helpers::AssetPath
  include Phlex::Rails::Helpers::ActionCableMetaTag
  include DeleteFrom

  # == Initialization ==

  sig do
    params(
      page_title: T.nilable(T.any(String, T::Array[String])),
      title: T.nilable(String),
      show_header: T.nilable(TrueClass),
      show_footer: T::Boolean,
      disable_cache: T::Boolean,
      container_size: T.any(Symbol, String),
      attributes: T.untyped,
    ).void
  end
  def initialize(
    page_title: nil,
    title: nil,
    show_header: nil,
    show_footer: false,
    disable_cache: false,
    container_size: :lg,
    **attributes
  )
    super(**attributes)
    @page_title = T.let(
      if page_title.is_a?(Array)
        page_title.reverse.compact.join(" | ")
      else
        page_title
      end,
      T.nilable(String),
    )
    @title = title
    @show_header = show_header
    @show_footer = show_footer
    @disable_cache = disable_cache
    @container_size = container_size

    @head_block = T.let(nil, T.nilable(T.proc.void))
    @navigation_block = T.let(nil, T.nilable(T.proc.void))
    @alert_blocks = T.let([], T::Array[T.proc.void])
  end

  # == Template ==

  sig { override.params(content: T.proc.void).void }
  def view_template(&content)
    attributes = @attributes
    body_attributes = delete_from(attributes, :class, :data)

    content_html = capture(&content)

    doctype

    html(**mix(
      { data: { hotwire_native_platform: } },
      attributes,
    )) do
      head do
        if (site_title = self.site_title)
          title { site_title }
        end

        meta(charset: "UTF-8")
        meta(name: "viewport", content: "width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover")
        meta(name: "apple-mobile-web-app-capable", content: "yes")
        meta(name: "application-name", content: SmallerWorld.application.site_name)
        meta(name: "mobile-web-app-capable", content: "yes")
        meta(name: "view-transition", content: "same-origin")
        meta(name: "env", content: Rails.env)

        csrf_meta_tags
        csp_meta_tag
        action_cable_meta_tag

        # == Turbo
        meta(name: "turbo-refresh-scroll", content: "preserve")
        if @disable_cache
          meta(name: "turbo-cache-control", content: "no-cache")
        end

        # == Favicons
        link(rel: "shortcut icon", href: "/favicon.ico")
        link(rel: "icon", href: "/favicon-96x96.png", type: "image/png", sizes: "96x96")
        link(rel: "apple-touch-icon", sizes: "180x180", href: "/apple-touch-icon.png")
        link(rel: "manifest", href: pwa_manifest_path(format: :json))

        # == Fonts
        link(rel: "preconnect", href: "https://fonts.googleapis.com")
        link(rel: "preconnect", href: "https://fonts.gstatic.com", crossorigin: true)
        link(
          rel: "stylesheet",
          href: "https://fonts.googleapis.com/css2?family=Figtree:wght@300..900&family=Manrope:wght@200..800&family=Single+Day&display=swap",
        )

        # == Assets
        stylesheet_link_tag("application", "data-turbo-track": "reload")
        stylesheet_link_tag("application.bundle", "data-turbo-track": "reload")
        javascript_include_tag("application", "data-turbo-track": "reload", type: "module")

        # == Meta & OpenGraphh
        if (description = Rails.configuration.x.site.description)
          meta(name: "description", content: description)
        end
        og_tags
        twitter_tags

        # == Head
        @head_block&.call
      end

      body(**mix(
        {
          class: "app-layout",
          style: {
            "--container-size": container_size_value,
          },
          data: {
            controller: [
              "page-load-bridge",
              "notification-permission-bridge",
              "notifications-status",
              "page-visibility",
            ],
            notifications_status_push_token_saved_value: Current.device&.push_token?,
            action: [
              "notification-permission-bridge:retrieved->notifications-status#update",
              "page-visibility:visible->notification-permission-bridge#get",
            ],
          },
        },
        body_attributes,
      )) do
        if @show_header || !hotwire_native_app?
          Components::AppHeader()
        end
        main do
          @navigation_block&.call
          section(class: "app-alerts") do
            Components::AppFlashes()
            @alert_blocks.each(&:call)
          end
          raw(content_html) # rubocop:disable Rails/OutputSafety
        end
        Components::AppFooter() if @show_footer
        confetti_canvas
        logs_container
        toasts_container
        contact_links_container

        if (current_user = Current.user)
          # Auto-update user time zone
          Components::AccountTimeZoneForm(current_user:)
          Components::AccountNotificationReconciliationForm() if hotwire_native_app?
        end
      end
    end
  end

  # == Interface ==

  sig { params(content: T.proc.void).void }
  def with_head(&content)
    @head_block = content
  end

  sig do
    params(attributes: T.untyped, content: T.proc.params(navigation_bar: Components::AppNavigationBar).void).void
  end
  def with_navigation(**attributes, &content)
    @navigation_block = -> { Components::AppNavigationBar(**attributes, &content) }
  end

  sig { params(content: T.proc.void).void }
  def with_alert(&content)
    @alert_blocks << content
  end

  sig { params(element: Symbol, attributes: T.untyped, content: T.nilable(T.proc.void)).void }
  def page_container(element: :section, **attributes, &content)
    public_send(element, **mix({ class: "page-container" }, attributes), &content)
  end

  private

  # == Helpers ==

  sig { returns(T.nilable(String)) }
  def root_domain
    url_options[:host]
  end

  sig { returns(String) }
  def container_size_value
    case @container_size
    when Symbol
      "var(--container-#{@container_size})"
    when String
      @container_size
    end
  end

  sig { returns(T.nilable(String)) }
  def site_title
    return @site_title if defined?(@site_title)

    @site_title ||= T.let(
      @title ||
        if hotwire_native_app?
          @page_title
        else
          [ @page_title, SmallerWorld.application.site_name ]
            .compact
            .join(" | ")
        end,
      T.nilable(String),
    )
  end

  sig { void }
  def og_tags
    meta(property: "og:type", content: "website")
    meta(property: "og:url", content: root_url)
    if @page_title
      meta(property: "og:title", content: @page_title)
    end
    if (description = Rails.configuration.x.site.description)
      meta(property: "og:description", content: description)
    end
    meta(property: "og:image", content: asset_path("/banner.png"))
  end

  sig { void }
  def twitter_tags
    meta(name: "twitter:card", content: "summary_large_image")
    if (domain = root_domain)
      meta(property: "twitter:domain", content: domain)
    end
    meta(property: "twitter:url", content: root_url)
    if @page_title
      meta(name: "twitter:title", content: @page_title)
    end
    if (description = Rails.configuration.x.site.description)
      meta(name: "twitter:description", content: description)
    end
    meta(name: "twitter:image", content: "/banner.png")
  end

  sig { void }
  def confetti_canvas
    canvas(
      id: SmallerWorld.application.confetti_canvas_id,
      aria: { hidden: "true" },
      class: "fixed inset-0 pointer-events-none z-50",
      data: {
        turbo_permanent: true,
      },
    )
  end

  sig { void }
  def logs_container
    div(id: "logs", hidden: true)
  end

  sig { void }
  def toasts_container
    div(id: "toasts") do
      div(data: {
        turbo_permanent: true,
        controller: "toaster",
        action: "toast@document->toaster#toast turbo:before-cache@document->toaster#unmount",
      })
      # if (message = flash[:notice])
      #   Components::StreamedToast(message:, type: :info)
      # end
      # if (message = flash[:alert])
      #   Components::StreamedToast(message:, type: :warning)
      # end
    end
  end

  sig { void }
  def contact_links_container
    div(id: "contact_links", hidden: true)
  end
end
