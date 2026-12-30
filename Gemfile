# frozen_string_literal: true

source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.7"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", "~> 8.0"
# Bundle and transpile JavaScript [https://github.com/rails/jsbundling-rails]
gem "jsbundling-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Bundle and process CSS [https://github.com/rails/cssbundling-rails]
gem "cssbundling-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
# gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: [ :windows, :jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 2.2"
gem "ruby-vips", "~> 2.3", require: false
gem "mini_magick", "~> 5.3", group: :development, require: false # or else Tapioca rbi generation fails

# Use Active Storage with S3-compatible services (Cloudflare R2)
gem "aws-sdk-s3", require: false

# Typecheck code at runtime
gem "sorbet-runtime"

# Perform full text search with Postgres
gem "pg_search", "~> 2.4"

# Inline CSS into email templates (& generate text versions of emails)
gem "premailer-rails"
gem "premailer", "~> 1.33"

# Build views with Ruby
gem "phlex-rails", "~> 2.4"
gem "phlex-icons-huge", github: "hulloitskai/phlex-icons", branch: "huge-gem"

# Declare enum attributes with Enumerize
gem "enumerize", "~> 3.0"

# Create human-friendly identifiers for models
gem "friendly_id", "~> 5.7"

# Fast HTTP client
gem "http", "~> 6.0"

# Enforce a canonical host
gem "rack-canonical-host", "~> 1.3"

# Active Job dashboard
gem "mission_control-jobs"

# Paginate with Pagy
gem "pagy", "~> 43.8"

# Parse and format phone numbers with phonelib
gem "phonelib", "~> 0.11.0"

# Cache-friendly, client-side local time
gem "local_time"

# Log errors to Sentry
gem "sentry-rails"
gem "sentry-ruby"

# Safer hash traversal with dig!
gem "dig_bang"

# Automated post-deploy tasks
gem "after_party"

# Use the auto_link helper to automatically link URLs in text
gem "rails_autolink", "~> 1.1"

# Add PostGIS support
gem "activerecord-postgis-adapter"
gem "rgeo"

# Validate email addresses
gem "email_validator", "~> 2.2"

# Render inline SVGs in views
gem "inline_svg", "~> 1.10"

# Validate Active Storage attachments
gem "active_storage_validations", "~> 4.1"

# Rich text editing with Lexxy
gem "lexxy", "~> 1.0.4"

# ISO 3166 country data
gem "countries", "~> 8.1"

# Implement permissions with Action Policy
gem "action_policy", "~> 0.7.6"

# Render QR codes
gem "rqrcode", "~> 3.2"

# Up-to-date Emoji Regex
gem "unicode-emoji", "~> 4.2", require: "unicode/emoji"

# Telnyx client
gem "telnyx", "~> 5.175"
gem "standardwebhooks", "~> 1.1"

# Push notification with Action Push Native
gem "action_push_native", "~> 0.3.1"

# Detect device name
gem "device_detector", "~> 1.1"

# Concurrent operations
gem "concurrent-ruby", "~> 1.3"

# Shorten/expand UUIDs
gem "shortuuid", "~> 0.6.0"

# Run callbacks after ActiveStorage attachment changes
gem "after_attached", "~> 0.1.1"

# Ruby accessors on steroids
gem "smart_properties", "~> 1.17"

# Add typed stores to ActiveRecord
gem "activerecord-typedstore", "~> 1.6"

# Soft deletes for ActiveRecord
gem "discard", "~> 2.0"

# Protect user data, Rails console audit logs in production
gem "console1984"

# Render forms with Superform
gem "superform", "~> 0.7.0"

# Send transactional emails with Resend
gem "resend", "~> 1.25"

# More compact message from ActiveSupport::MessageVerifier
gem "msgpack", "~> 1.8"

# Make Ruby raise a NameError if you read an undefined instance variable
gem "strict_ivars", "~> 1.0", require: false

group :development, :test do
  # Run tests with Minitest
  gem "minitest", "~> 6.1.0"
  gem "minitest-mock", "~> 5.27"

  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: [ :mri, :windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Generate Sorbet types from Rails code
  gem "tapioca", ">= 0.19.2", require: false

  # Auto-detect and warn about N+1 queries
  gem "prosopite"
  gem "pg_query"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # Linting with Rubocop
  gem "rubocop", require: false
  gem "rubocop-capybara", require: false
  gem "rubocop-performance", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-sorbet", require: false
  gem "rubocop-shopify", require: false
  gem "rubocop-minitest", require: false
  gem "ruby-lsp", require: false

  # Type checking with Sorbet
  gem "sorbet", "0.6.13704", require: false

  # Live-reload for Hotwire
  gem "hotwire-spark", "~> 0.1.13"

  # Improve Propshaft development performance
  gem "listen", require: false

  # Annotate models and routes
  gem "annotaterb", require: false

  # Generate a standard Rails Dockerfile
  gem "dockerfile-rails"

  # Preview Action Mailer emails sent in development
  gem "letter_opener"

  # Keep database in sync with Git branches
  gem "actual_db_schema"

  # Seed database with fake data for dev and testing
  gem "faker"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "capybara-playwright-driver", require: false
  gem "playwright-ruby-client", "1.65.0", require: false
end

group :production do
  # Fix request.ip and request.remote_ip in Rails when using Cloudflare
  gem "cloudflare-rails", "~> 7.0"
end
