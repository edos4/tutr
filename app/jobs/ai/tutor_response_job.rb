module Ai
  class TutorResponseJob < ApplicationJob
    queue_as :critical

    def perform(ai_tutor_log_id)
      log = AiTutorLog.find(ai_tutor_log_id)
      service = Ai::TutorService.new(user: log.user, lesson: log.lesson, prompt_text: log.prompt, log: log)
      result = service.call

      Rails.logger.info("TutorResponseJob log_id=#{log.id} tokens_used=#{result.tokens_used}") if result.is_a?(AiTutorLog)

      return result if result.is_a?(AiTutorLog)

      log.update!(status: :failed, completed_at: Time.current)
      result
    rescue StandardError
      log&.update!(status: :failed, completed_at: Time.current)
      raise
    end
  end
end