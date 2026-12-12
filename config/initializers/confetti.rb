# typed: strict
# frozen_string_literal: true

class SmallerWorld::Application
  # == Configuration ==

  config.x.confetti.canvas_id = "confetti_canvas"

  # == Helpers ==

  sig { returns(String) }
  def confetti_canvas_id = config.x.confetti.canvas_id
end
