# typed: strict
# frozen_string_literal: true

class Views::UiDocs::Alert < Views::UiDocs::Base
  sig { override.void }
  def view_template
    component_layout_for("alert", "displays a callout for user attention.") do
      preview do
        div(class: "grid w-full max-w-md items-start gap-4") do
          Components::Alert() do |alert|
            Icon("huge/checkmark-circle-01")
            alert.title { "payment successful" }
            alert.description { "your payment of $29.99 has been processed. a receipt has been sent to your email address." }
          end
          Components::Alert() do |alert|
            Icon("huge/information-circle")
            alert.title { "new feature available" }
            alert.description { "we've added dark mode support. you can enable it in your account settings." }
          end
        end
      end

      doc_section("usage", "call Components::Alert in a phlex view and use its block to fill the slots.") do
        snippet(<<~RUBY_EXAMPLE)
          Components::Alert() do |alert|
            Icon("huge/information-circle")
            alert.title { "heads up!" }
            alert.description { "you can add components and dependencies to your app using the cli." }
            alert.action { Components::Button(variant: :outline) { "enable" } }
          end
        RUBY_EXAMPLE
      end

      doc_section("composition", "use the following composition to build an alert.") do
        snippet(<<~TREE)
          Components::Alert
          ├── Icon
          ├── alert.title
          ├── alert.description
          └── alert.action
        TREE
      end

      example("basic", "a basic alert with an icon, title and description.") do
        Components::Alert(class: "max-w-md") do |alert|
          Icon("huge/checkmark-circle-01")
          alert.title { "account updated successfully" }
          alert.description { "your profile information has been saved. changes will be reflected immediately." }
        end
      end

      example("destructive", "use variant: :destructive to create a destructive alert.") do
        Components::Alert(variant: :destructive, class: "max-w-md") do |alert|
          Icon("huge/alert-circle")
          alert.title { "payment failed" }
          alert.description { "your payment could not be processed. please check your payment method and try again." }
        end
      end

      example("action", "use alert.action to add a button or other action element to the alert.") do
        Components::Alert(class: "max-w-md") do |alert|
          alert.title { "dark mode is now available" }
          alert.description { "enable it under your profile settings to get started." }
          alert.action { Components::Button(size: :xs) { "enable" } }
        end
      end

      example("custom colors", "add light and dark color classes to customize the alert.") do
        Components::Alert(class: "max-w-md border-amber-200 bg-amber-50 text-amber-900 dark:border-amber-900 dark:bg-amber-950 dark:text-amber-50") do |alert|
          Icon("huge/alert-01")
          alert.title { "your subscription will expire in 3 days." }
          alert.description { "renew now to avoid service interruption or upgrade to a paid plan to continue using the service." }
        end
      end

      rtl_example do
        messages = case example_language
        when "ar"
          [
            [ "تم الدفع بنجاح", "تمت معالجة دفعتك البالغة 29.99 دولارًا. تم إرسال إيصال إلى عنوان بريدك الإلكتروني." ],
            [ "ميزة جديدة متاحة", "لقد أضفنا دعم الوضع الداكن. يمكنك تفعيله في إعدادات حسابك." ],
          ]
        when "he"
          [
            [ "התשלום בוצע בהצלחה", "התשלום שלך בסך 29.99 דולר עובד. קבלה נשלחה לכתובת האימייל שלך." ],
            [ "תכונה חדשה זמינה", "הוספנו תמיכה במצב כהה. אתה יכול להפעיל אותו בהגדרות החשבון שלך." ],
          ]
        else
          [
            [ "payment successful", "your payment of $29.99 has been processed. a receipt has been sent to your email address." ],
            [ "new feature available", "we've added dark mode support. you can enable it in your account settings." ],
          ]
        end
        div(dir: example_language == "en" ? "ltr" : "rtl", lang: example_language, class: "grid w-full max-w-md gap-4") do
          %w[huge/checkmark-circle-01 huge/information-circle].zip(messages).each do |icon, (title, description)|
            Components::Alert() do |alert|
              Icon(icon)
              alert.title { title }
              alert.description { description }
            end
          end
        end
      end

      doc_section("api reference") do
        api_entry("Components::Alert", "displays a callout for user attention.", "variant", ":default | :destructive", ":default")
        api_entry("alert.title", "displays the title of the alert.", "class", "String", "—")
        api_entry("alert.description", "displays the description or content of the alert.", "class", "String", "—")
        api_entry("alert.action", "positions an action at the top end of the alert.", "class", "String", "—")
      end
    end
  end
end
