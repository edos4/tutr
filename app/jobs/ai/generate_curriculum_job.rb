module Ai
  class GenerateCurriculumJob < ApplicationJob
    queue_as :default
    LOCK_TTL = 30.minutes

    retry_on StandardError, attempts: 3 do |job, error|
      course = Course.find_by(id: job.arguments.first)
      course&.update!(generation_status: :failed)
      Rails.logger.error("GenerateCurriculumJob exhausted retries for course #{job.arguments.first}: #{error.message}")
    end

    def perform(course_id)
      acquired_lock = acquire_lock(course_id)
      return unless acquired_lock

      course = Course.find(course_id)
      course.update!(generation_status: :generating)

      result = Ai::CurriculumGenerator.new(course: course).call

      course.update!(generation_status: :completed)
      Rails.logger.info("GenerateCurriculumJob course_id=#{course.id} tokens_used=#{result.respond_to?(:tokens_used) ? result.tokens_used : nil}")
    rescue StandardError
      course&.update!(generation_status: :failed)
      raise
    ensure
      release_lock(course_id) if acquired_lock
    end

    private

    def acquire_lock(course_id)
      Rails.cache.write(lock_key(course_id), true, unless_exist: true, expires_in: LOCK_TTL)
    end

    def release_lock(course_id)
      Rails.cache.delete(lock_key(course_id))
    end

    def lock_key(course_id)
      "job-lock:generate-curriculum:#{course_id}"
    end
  end
end