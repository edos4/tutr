module Ai
  class RemediateWeaknessJob < ApplicationJob
    queue_as :default

    MAX_ATTEMPTS = 3
    LOCK_TTL = 30.minutes

    def perform(user_id, topic)
      acquired_lock = acquire_lock(user_id, topic)
      return unless acquired_lock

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
        release_lock(user_id, topic) if acquired_lock
      end
    end

    private

    def acquire_lock(user_id, topic)
      Rails.cache.write(lock_key(user_id, topic), true, unless_exist: true, expires_in: LOCK_TTL)
    end

    def release_lock(user_id, topic)
      Rails.cache.delete(lock_key(user_id, topic))
    end

    def lock_key(user_id, topic)
      "job-lock:remediation:user:#{user_id}:topic:#{topic}"
    end
  end
end