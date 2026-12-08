# typed: strict
# frozen_string_literal: true

return unless Rails.env.development?

Rails.application.configure do
  config.hotwire.spark.html_paths << "app/components"
  config.hotwire.spark.html_reload_method = :replace
  config.hotwire.spark.logging = true
end
