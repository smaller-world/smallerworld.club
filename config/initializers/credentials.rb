# typed: strict
# frozen_string_literal: true

class SmallerWorld::Application
  class << self
    delegate :credentials, to: :instance
  end
end
