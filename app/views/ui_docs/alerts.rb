# typed: strict
# frozen_string_literal: true

class Views::UiDocs::Alerts < Views::Base
  sig { override.void }
  def view_template
    Components::AppLayout(page_title: [ "ui", "alerts" ]) do |layout|
      layout.page_container do
        div(class: "mx-auto w-full max-w-2xl space-y-10 py-8") do
          a(href: ui_docs_path, class: "inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground") do
            Icon("huge/arrow-left-01", class: "size-5")
            plain("components")
          end

          header(class: "space-y-1") do
            h1(class: "text-3xl font-bold tracking-tight") { "alert" }
            p(class: "text-muted-foreground") { "a callout for something that needs attention." }
          end

          preview do
            Components::Alert(class: "max-w-md") do |alert|
              Icon("huge/checkmark-circle-01")
              alert.title { "post saved" }
              alert.description { "your draft is ready when you are." }
            end
          end

          section(class: "space-y-4") do
            h2(class: "text-xl font-semibold tracking-tight") { "usage" }
            p { "add an icon, title, description, or action as needed. the default variant is :default." }
            snippet(<<~RUBY)
              Components::Alert do |alert|
                Icon("huge/checkmark-circle-01")
                alert.title { "post saved" }
                alert.description { "your draft is ready when you are." }
              end
            RUBY
          end

          section(class: "space-y-6") do
            h2(class: "text-xl font-semibold tracking-tight") { "examples" }

            example("destructive", "use variant: :destructive when something goes wrong.") do
              Components::Alert(variant: :destructive, class: "max-w-md") do |alert|
                Icon("huge/alert-01")
                alert.title { "couldn’t save your post" }
                alert.description { "keep this page open and try again." }
              end
            end

            example("with an action", "use alert.action for a short link or button.") do
              Components::Alert(class: "max-w-md") do |alert|
                alert.title { "more components" }
                alert.description { "browse the other ui demos." }
                alert.action { button_link_to("browse", ui_docs_path, variant: :outline, size: :xs) }
              end
            end

            example("custom colors", "pass theme classes to the alert and its slots.") do
              Components::Alert(class: "max-w-md bg-muted text-muted-foreground") do |alert|
                Icon("huge/information-circle")
                alert.title(class: "text-foreground") { "still a draft" }
                alert.description { "only you can see this post." }
              end
            end

            example("right to left", "set dir on the alert to follow the reading direction.") do
              Components::Alert(dir: :rtl, lang: "ar", class: "max-w-md") do |alert|
                Icon("huge/checkmark-circle-01")
                alert.title { "تم حفظ المسودة" }
                alert.description { "يمكنك العودة إليها لاحقًا." }
              end
            end
          end
        end
      end
    end
  end

  private

  sig { params(title: String, description: String, content: T.proc.void).void }
  def example(title, description, &content)
    section(class: "space-y-3") do
      h3(class: "font-semibold") { title }
      p(class: "text-sm text-muted-foreground") { description }
      preview(&content)
    end
  end

  sig { params(content: T.proc.void).void }
  def preview(&content)
    div(class: "flex flex-wrap items-center justify-center gap-4 rounded-lg border px-3 py-8 sm:p-10", &content)
  end

  sig { params(source: String).void }
  def snippet(source)
    pre(class: "overflow-x-auto rounded-lg border bg-muted/50 p-4 text-sm") do
      code { source.strip }
    end
  end
end
