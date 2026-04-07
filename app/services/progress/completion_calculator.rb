module Progress
  class CompletionCalculator
    def initialize(user:, course:)
      @user = user
      @course = course
    end

    def call
      stats = lesson_progress_stats
      lesson_count = stats.fetch('lesson_count').to_i
      return 0 if lesson_count.zero?

      denominator = lesson_count - stats.fetch('skipped_count').to_i
      return 0 if denominator.zero?

      completed_count = stats.fetch('completed_count').to_i
      ((completed_count.to_f / denominator) * 100).round
    end

    private

    def lesson_progress_stats
      @lesson_progress_stats ||= begin
        relation = Lesson.joins(:course_module)
                         .left_outer_joins(:lesson_progresses)
                         .where(course_modules: { course_id: @course.id })
                         .where('lesson_progresses.user_id = ? OR lesson_progresses.user_id IS NULL', @user.id)

        Lesson.connection.select_one(
          relation.select(
            'COUNT(DISTINCT lessons.id) AS lesson_count',
            sanitize_sql("COUNT(DISTINCT CASE WHEN lesson_progresses.status = ? THEN lessons.id END) AS skipped_count", LessonProgress.statuses[:skipped]),
            sanitize_sql("COUNT(DISTINCT CASE WHEN lesson_progresses.status = ? THEN lessons.id END) AS completed_count", LessonProgress.statuses[:completed])
          ).to_sql
        )
      end
    end

    def sanitize_sql(template, status)
      ActiveRecord::Base.send(:sanitize_sql_array, [template, status])
    end
  end
end