module Ai
  class GenerateCurriculumJob < ApplicationJob
    queue_as :default

    retry_on StandardError, attempts: 3 do |job, error|
      course = Course.find_by(id: job.arguments.first)
      course&.update!(generation_status: :failed)
      Rails.logger.error("GenerateCurriculumJob exhausted retries for course #{job.arguments.first}: #{error.message}")
    end

    def perform(course_id)
      course = Course.find(course_id)
      course.update!(generation_status: :generating)

      Ai::CurriculumGenerator.new(course: course).call

      course.update!(generation_status: :completed)
    rescue StandardError
      course&.update!(generation_status: :failed)
      raise
    end
  end
end