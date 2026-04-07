module Progress
  class CompletionCalculator
    def initialize(user:, course:)
      @user = user
      @course = course
    end

    def call
      lesson_ids = @course.lessons.pluck(:id)
      return 0 if lesson_ids.empty?

      progresses = @user.lesson_progresses.where(lesson_id: lesson_ids)
      skipped_ids = progresses.skipped.pluck(:lesson_id)
      denominator = lesson_ids - skipped_ids
      return 0 if denominator.empty?

      completed_count = progresses.completed.where(lesson_id: denominator).count
      ((completed_count.to_f / denominator.size) * 100).round
    end
  end
end