# typed: strict
# frozen_string_literal: true

require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module SmallerWorld
  extend T::Sig

  class Application < Rails::Application
    extend T::Sig

    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults(8.1)

    # == Rails Configuration ==

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib_once(ignore: [ "assets", "tasks", "extensions" ])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Disable HTTP basic auth for the jobs dashboard; access is instead gated
    # by `AdminController#verify_admin!`, inherited via the base
    # controller below.
    config.mission_control.jobs.http_basic_auth_enabled = false
    config.mission_control.jobs.base_controller_class = "::AdminController"

    # Set a PID file
    config.solid_queue.supervisor_pidfile = Rails.root.join("tmp/pids/jobs.pid")

    # TODO: Remove once the `encrypt_existing_post_bodies` after_party task has
    # run successfully in production. Required during the rollout so that rows
    # written before encryption can still be read until backfilled.
    # See: https://guides.rubyonrails.org/active_record_encryption.html#support-for-unencrypted-data
    #
    # NOTE: Removed 2026-06-15
    # config.active_record.encryption.support_unencrypted_data = true

    # Console1984 — audit + protect production console access
    config.console1984.ask_for_username_if_empty = true
    config.console1984.incinerate_after = 1.year

    # Load email images.
    config.action_mailer.asset_host = "http://localhost:3000"
  end

  sig { returns(SmallerWorld::Application) }
  def self.application
    T.cast(Rails.application, SmallerWorld::Application)
  end
end
