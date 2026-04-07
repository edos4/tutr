module Ai
  class RemediateWeaknessJob < ApplicationJob
    queue_as :default

    def perform(_user_id, _topic)
      # Implemented in Phase 8.
    end
  end
end