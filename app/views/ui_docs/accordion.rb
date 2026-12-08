# typed: strict
# frozen_string_literal: true

class Views::UiDocs::Accordion < Views::UiDocs::Base
  sig { override.void }
  def view_template
    component_layout_for("accordion", "a stack of controls that expand and collapse sections.") do
      preview do
        Components::Accordion(class: "max-w-lg") do |accordion|
          [
            [ "what are your shipping options?", "choose standard (5–7 days), express (2–3 days), or overnight delivery. international shipping is free." ],
            [ "what is your return policy?", "return unused items in their original packaging within 30 days. allow 5–7 business days for a refund." ],
            [ "how can i contact customer support?", "contact us by email, chat, or phone. expect a reply within 24 hours on business days." ],
          ].each_with_index do |(question, answer), index|
            accordion.item(open: index.zero?) do |item|
              item.trigger { question }
              item.content { answer }
            end
          end
        end
      end

      doc_section("usage", "set open: true on an item to expand it when the page loads.") do
        snippet(<<~RUBY_EXAMPLE)
          Components::Accordion() do |accordion|
            accordion.item(open: true) do |item|
              item.trigger { "is it accessible?" }
              item.content { "yes. the controls work with a keyboard." }
            end
          end
        RUBY_EXAMPLE
      end

      doc_section("composition") do
        snippet(<<~TREE)
          Components::Accordion
          ├── accordion.item
          │   ├── item.trigger
          │   └── item.content
          └── accordion.item
              ├── item.trigger
              └── item.content
        TREE
      end

      example("basic", "one item can be open at a time. the first item starts open.") do
        Components::Accordion(class: "max-w-lg") do |accordion|
          [
            [ "how do i reset my password?", "choose ‘forgot password’ on the sign-in page and enter your email. the reset link expires after 24 hours." ],
            [ "can i change my subscription plan?", "upgrade or downgrade from your account settings. changes take effect in your next billing cycle." ],
            [ "what payment methods do you accept?", "we accept major credit cards, paypal, and bank transfers." ],
          ].each_with_index do |(question, answer), index|
            accordion.item(open: index.zero?) do |item|
              item.trigger { question }
              item.content { answer }
            end
          end
        end
      end

      example("multiple", "pass multiple: true to let several items stay open together.") do
        Components::Accordion(multiple: true, class: "max-w-lg") do |accordion|
          [
            [ "notification settings", "choose which updates arrive by email or as push notifications." ],
            [ "privacy & security", "set up two-factor authentication, review sessions, and manage connected devices and data sharing." ],
            [ "billing & subscription", "check your plan and invoices, update your payment method, or cancel your subscription." ],
          ].each_with_index do |(question, answer), index|
            accordion.item(open: index.zero?) do |item|
              item.trigger { question }
              item.content { answer }
            end
          end
        end
      end

      example("disabled", "pass disabled: true to an individual item.") do
        Components::Accordion(class: "w-full") do |accordion|
          [
            [ "can i access my account history?", "your dashboard lists transactions, plan changes, and support tickets." ],
            [ "premium feature information", "upgrade your plan to access details about premium features." ],
            [ "how do i update my email address?", "change your address in account settings, then confirm it using the email sent to your new address." ],
          ].each_with_index do |(question, answer), index|
            accordion.item(disabled: index == 1) do |item|
              item.trigger { question }
              item.content { answer }
            end
          end
        end
      end

      example("borders", "the default style includes borders. this example adds a smaller corner radius and more horizontal padding.") do
        Components::Accordion(class: "max-w-lg rounded-lg border") do |accordion|
          [
            [ "how does billing work?", "monthly and annual plans bill at the start of each cycle. you can cancel anytime." ],
            [ "is my data secure?", "data is encrypted at rest and in transit, and security is reviewed by independent auditors." ],
            [ "what integrations do you support?", "connect tools like slack, zapier, or salesforce, or build your own integration via the api or webhooks." ],
          ].each_with_index do |(question, answer), index|
            accordion.item(open: index.zero?, class: "border-b px-4 last:border-b-0") do |item|
              item.trigger { question }
              item.content { answer }
            end
          end
        end
      end

      example("card", "place an accordion inside a card.") do
        Components::Card(class: "w-full max-w-sm") do |card|
          card.header do
            card.title { "subscription & billing" }
            card.description { "common questions about plans, payments, and cancellations." }
          end
          card.content do
            Components::Accordion() do |accordion|
              [
                [ "what subscription plans do you offer?", "starter costs $9 a month, professional $29, and enterprise $99. higher tiers add storage, support, and collaboration tools." ],
                [ "how does billing work?", "billing runs automatically at the start of each cycle. we email an invoice after each payment." ],
                [ "how do i cancel my subscription?", "cancel in account settings. your access continues through the end of the billing period." ],
              ].each_with_index do |(question, answer), index|
                accordion.item(open: index.zero?) do |item|
                  item.trigger { question }
                  item.content { answer }
                end
              end
            end
          end
        end
      end

      rtl_example do
        messages = case example_language
        when "ar"
          [
            [ "كيف يمكنني إعادة تعيين كلمة المرور؟", "اختر «نسيت كلمة المرور» وأدخل بريدك الإلكتروني. تنتهي صلاحية الرابط بعد ٢٤ ساعة." ],
            [ "هل يمكنني تغيير خطة الاشتراك الخاصة بي؟", "يمكنك تغيير خطتك من إعدادات الحساب. يسري التغيير في دورة الفوترة التالية." ],
            [ "ما هي طرق الدفع التي تقبلونها؟", "نقبل بطاقات الائتمان وباي بال والتحويلات المصرفية." ],
          ]
        when "he"
          [
            [ "איך אני מאפס את הסיסמה שלי?", "בחרו באפשרות ׳שכחתי סיסמה׳ והזינו את כתובת הדוא״ל. הקישור יפוג אחרי 24 שעות." ],
            [ "האם אני יכול לשנות את תוכנית המנוי שלי?", "אפשר לשנות את התוכנית בהגדרות החשבון. השינוי יחול במחזור החיוב הבא." ],
            [ "אילו אמצעי תשלום אתם מקבלים?", "אנו מקבלים כרטיסי אשראי, פייפאל והעברות בנקאיות." ],
          ]
        else
          [
            [ "how do i reset my password?", "choose ‘forgot password’ and enter your email. the reset link expires after 24 hours." ],
            [ "can i change my subscription plan?", "change your plan in account settings. it takes effect in your next billing cycle." ],
            [ "what payment methods do you accept?", "we accept major credit cards, paypal, and bank transfers." ],
          ]
        end

        Components::Accordion(dir: example_language == "en" ? "ltr" : "rtl", lang: example_language, class: "max-w-md") do |accordion|
          messages.each_with_index do |(question, answer), index|
            accordion.item(open: index.zero?) do |item|
              item.trigger { question }
              item.content { answer }
            end
          end
        end
      end

      doc_section("api reference") do
        api_entry("Components::Accordion", "groups items and limits how many can open.", "multiple", "Boolean", "false")
        api_entry("accordion.item", "sets the initial disclosure state.", "open", "Boolean", "false")
        api_entry("accordion.item", "disables the item's trigger.", "disabled", "Boolean", "false")
        api_entry("item.trigger", "renders the disclosure control.", "disabled", "Boolean", "inherits from item")
        api_entry("item.content", "renders content inside the disclosure. collapsed content stays in the dom.", "class", "String", "—")
        a(href: "https://base-ui.com/react/components/accordion", class: "link") { "base ui accordion reference" }
      end
    end
  end
end
