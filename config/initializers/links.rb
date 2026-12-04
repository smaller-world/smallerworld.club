# typed: strict
# frozen_string_literal: true

class SmallerWorld::Application
  # == Configuration ==

  config.x.links.github_url = "https://github.com/smaller-world/smallerworld.club"
  config.x.links.fly_url = "https://fly.io/apps/smallerworld"
  config.x.links.logs_url = "https://fly-metrics.net/d/fly-logs/fly-logs?orgId=256205&var-app=smallerworld"
  config.x.links.metrics_url = "https://fly-metrics.net/d/fly-app/fly-app?orgId=256205&var-app=smallerworld"
  config.x.links.sentry_url = "https://smallerworld.sentry.io/issues/?limit=5&project=4511453980327936&query=error.unhandled%3Atrue%20is%3Aunresolved&sort=freq&statsPeriod=14d"
  config.x.links.install_url = "https://smallerworld.instally.io/t8rnd9"
  config.x.links.ci_url = "https://github.com/smaller-world/smallerworld.club/actions"

  # == Helpers ==

  sig { returns(String) }
  def install_url = config.x.links.install_url

  sig { returns(String) }
  def github_url = config.x.links.github_url

  sig { returns(String) }
  def fly_url = config.x.links.fly_url

  sig { returns(String) }
  def logs_url = config.x.links.logs_url

  sig { returns(String) }
  def metrics_url = config.x.links.metrics_url

  sig { returns(String) }
  def sentry_url = config.x.links.sentry_url

  sig { returns(String) }
  def ci_url = config.x.links.ci_url
end
