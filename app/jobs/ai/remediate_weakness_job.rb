module Ai
  class RemediateWeaknessJob < ApplicationJob
    queue_as :default

    MAX_ATTEMPTS = 3

    def perform(user_id, topic)
      attempts = 0
      Ai::RemediationEngine.mark_in_progress(user_id: user_id, topic: topic)

      begin
        attempts += 1
        Ai::RemediationEngine.new(user_id: user_id, topic: topic).call
      rescue StandardError => error
        retry if attempts < MAX_ATTEMPTS

        Rails.logger.error("RemediateWeaknessJob exhausted retries for user #{user_id} topic #{topic}: #{error.message}")
      ensure
        Ai::RemediationEngine.clear_in_progress(user_id: user_id, topic: topic)
      end
    end
  end
end