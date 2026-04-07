module Accountability
  class ScheduleChecker
    def initialize(user:, course:)
      @user = user
      @course = course
    end

    def call
      enrollment = @user.enrollments.find_by(course: @course)
      raise ActiveRecord::RecordNotFound, 'Enrollment not found' if enrollment.nil?

      lesson_ids = @course.lessons.pluck(:id)
      progresses = @user.lesson_progresses.where(lesson_id: lesson_ids)
      overdue_progresses = progresses.where('due_at < ?', Time.current).where.not(status: :completed)
      completed_count = progresses.completed.count
      remaining_count = [lesson_ids.count - completed_count, 0].max
      days_behind = overdue_progresses.exists? ? (Date.current - overdue_progresses.minimum(:due_at).to_date).to_i : 0
      projected_completion_date = projection_for(enrollment: enrollment, remaining_count: remaining_count, completed_count: completed_count)
      behind_schedule = overdue_progresses.exists?

      enrollment.update!(behind_schedule: behind_schedule)

      {
        behind_schedule: behind_schedule,
        overdue_count: overdue_progresses.count,
        days_behind: days_behind,
        projected_completion_date: projected_completion_date,
        course_id: @course.id
      }
    end

    private

    def projection_for(enrollment:, remaining_count:, completed_count:)
      return Date.current if remaining_count.zero?

      elapsed_days = [(Date.current - enrollment.enrolled_at.to_date).to_i, 1].max
      pace = completed_count.to_f / elapsed_days
      projected_days = if pace.positive?
                         (remaining_count / pace).ceil
                       else
                         remaining_count
                       end

      Date.current + projected_days
    end
  end
end