# typed: strict
# frozen_string_literal: true

require "prism"

class Views::UiDocs::Base < Views::Base
  private

  # == Helpers ==

  sig { params(name: String, description: String, content: T.proc.void).void }
  def component_layout_for(name, description, &content)
    Components::AppLayout(page_title: [ "ui docs", name ]) do |layout|
      layout.with_navigation(class: "max-w-2xl") do |navigation_bar|
        navigation_bar.button_link_to(
          "all components",
          ui_docs_path,
          icon: "huge/link-backward",
        )
      end

      layout.page_container(class: "max-w-2xl") do
        header(class: "space-y-1") do
          h1(class: "text-3xl font-bold tracking-tight") { name }
          p(class: "text-muted-foreground") { description }
        end
        div(class: "space-y-8") do
          yield
        end
      end
    end
  end

  sig { params(title: String, description: T.nilable(String), content: T.proc.void).void }
  def doc_section(title, description = nil, &content)
    section(id: title.parameterize, class: "space-y-2") do
      div do
        h2(class: "text-2xl font-semibold tracking-tight") { title }
        p(class: "text-sm text-muted-foreground") { description } if description
      end
      yield
    end
  end

  sig { params(title: String, description: T.nilable(String), content: T.proc.void).void }
  def example(title, description = nil, &content)
    doc_section(title, description) { preview(&content) }
  end

  sig { params(content: T.proc.void).void }
  def preview(&content)
    div(class: "min-w-0 overflow-hidden rounded-lg border") do
      div(class: "flex flex-wrap items-center justify-center gap-4 px-3 py-8 sm:p-10", &content)
      details(class: "border-t") do
        summary(class: "cursor-pointer px-4 py-2 text-sm") { "view code" }
        snippet(example_source(content))
      end
    end
  end

  # Read the rendered block so the displayed Ruby stays in sync with the preview.
  sig { params(content: T.proc.void).returns(String) }
  def example_source(content)
    path, line = content.source_location
    @syntax ||= T.let({}, T.nilable(T::Hash[String, Prism::Node]))
    tree = @syntax[path] ||= Prism.parse_file(path).value
    block = tree.breadth_first_search { |node| node.is_a?(Prism::BlockNode) && node.location.start_line == line }
    unless block.is_a?(Prism::BlockNode) && (body = block.body)
      raise ArgumentError, "expected a nonempty preview block at #{path}:#{line}"
    end

    (" " * body.location.start_column + body.slice).strip_heredoc
  end

  sig { params(source: String).void }
  def snippet(source)
    pre(class: "overflow-x-auto rounded-lg bg-muted/50 p-4 text-sm") { code { source.strip } }
  end

  sig { returns(String) }
  def example_language
    lang = view_context.params[:lang]
    %w[en he].include?(lang) ? lang : "ar"
  end

  sig { params(content: T.proc.void).void }
  def rtl_example(&content)
    doc_section("rtl") do
      p do
        plain("to enable rtl support in shadcn/ui, see the ")
        a(class: "link", href: "https://ui.shadcn.com/docs/rtl") { "rtl configuration guide" }
        plain(".")
      end
      nav(aria: { label: "example language" }, class: "flex gap-3 text-sm") do
        { "ar" => "العربية", "he" => "עברית", "en" => "english" }.each do |lang, label|
          a(href: "?lang=#{lang}#rtl", lang: lang, class: "link", aria: { current: ("true" if example_language == lang) }) { label }
        end
      end
      preview(&content)
    end
  end

  sig { params(name: String, description: String, prop: String, type: String, default: String).void }
  def api_entry(name, description, prop, type, default)
    div(class: "space-y-2") do
      div do
        h3(class: "font-semibold") do
          code(class: "text-sm") { name }
        end
        p(class: "text-sm text-muted-foreground") { description }
      end
      table(class: "w-full text-start text-sm") do
        thead { tr { %w[prop type default].each { |label| th(scope: "col", class: "text-start") { label } } } }
        tbody { tr { [ prop, type, default ].each { |value| td(class: "border-t py-2") { code { value } } } } }
      end
    end
  end
end
