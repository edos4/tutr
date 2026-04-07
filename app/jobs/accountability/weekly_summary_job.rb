module Accountability
  class WeeklySummaryJob < ApplicationJob
    queue_as :default

    def perform
      Course.includes(:enrollments, :lessons).find_each do |course|
        active_enrollments = course.enrollments.active_only.includes(:user)
        summaries = active_enrollments.map do |enrollment|
          Accountability::ScheduleChecker.new(user: enrollment.user, course: course).call
        end

        behind_count = summaries.count { |summary| summary[:behind_schedule] }
        average_days_behind = if summaries.empty?
                                0
                              else
                                (summaries.sum { |summary| summary[:days_behind] }.to_f / summaries.size).round(2)
                              end
        completion_velocity = if active_enrollments.empty?
                                0
                              else
                                active_enrollments.sum do |enrollment|
                                  Progress::CompletionCalculator.new(user: enrollment.user, course: course).call
                                end.to_f / active_enrollments.size
                              end

        cache_key = "summary:course:#{course.id}:week:#{Date.current.cweek}:#{Date.current.year}"
        ai_content = AiContent.find_or_initialize_by(cache_key: cache_key)
        ai_content.update!(
          content_type: :summary,
          body: {
            course: { id: course.id, title: course.title },
            behind_count: behind_count,
            average_days_behind: average_days_behind,
            completion_velocity: completion_velocity.round(2)
          }.to_json,
          generated_at: Time.current,
          model_used: 'accountability-summary',
          tokens_used: 0,
          metadata: { course_id: course.id, active_enrollment_count: active_enrollments.size }
        )
      end
    end
  end
end