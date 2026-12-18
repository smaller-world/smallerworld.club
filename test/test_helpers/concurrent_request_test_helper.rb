# typed: strict
# frozen_string_literal: true

require "timeout"

module ConcurrentRequestTestHelper
  extend T::Sig
  extend T::Helpers
  requires_ancestor { ActionDispatch::IntegrationTest }

  sig do
    params(
      clients: T::Array[ActionDispatch::Integration::Session],
      model: T.class_of(ActiveRecord::Base),
      request: T.proc.params(client: ActionDispatch::Integration::Session).void,
    ).void
  end
  def race_requests_after_loading(clients, model, &request)
    barrier = Concurrent::CyclicBarrier.new(clients.size)
    threads = T.let([], T::Array[Thread])

    clients.each do |client|
      threads << Thread.new do
        worker = Thread.current
        loaded = T.let(false, T::Boolean)
        # Pause only the first load in this request. A later reload under lock
        # must be free to finish before the next request acquires the lock.
        observe = lambda do |event|
          next if loaded || Thread.current != worker
          next unless event.payload[:class_name] == model.name && event.payload[:record_count].positive?

          loaded = true
          raise "Timed out waiting for both requests to load #{model}" unless barrier.wait(5)
        end

        ActiveSupport::Notifications.subscribed(observe, "instantiation.active_record") do
          yield(client)
        end
        raise "Request never loaded #{model}" unless loaded
      end
    end

    Timeout.timeout(10) { threads.each(&:value) }
  ensure
    threads&.each { |thread| thread.kill if thread.alive? }
    threads&.each(&:join)
  end
end
