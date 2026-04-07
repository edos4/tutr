module Progress
  class LessonCompleter
    def initialize(user:, lesson:)
      @user = user
      @lesson = lesson
    end

    def call
      progress = @user.lesson_progresses.find_or_initialize_by(lesson: @lesson)
      return progress if progress.completed?

      progress.status = :completed
      progress.started_at ||= Time.current
      progress.completed_at = Time.current
      progress.due_at ||= Progress::Initializer.due_at_for(Time.current, @lesson)
      progress.save!
      Accountability::StreakTracker.new(user: @user).call(completed_on: progress.completed_at.to_date)
      progress
    end
  end
end