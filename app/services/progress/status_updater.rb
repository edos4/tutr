module Progress
  class StatusUpdater
    def initialize(user:, lesson:, status:)
      @user = user
      @lesson = lesson
      @status = status.to_s
    end

    def call
      return complete_lesson if @status == 'completed'

      progress = @user.lesson_progresses.find_or_initialize_by(lesson: @lesson)
      progress.started_at ||= Time.current unless @status == 'not_started'
      progress.due_at ||= Progress::Initializer.due_at_for(Time.current, @lesson)
      progress.status = @status
      progress.completed_at = nil
      progress.save!
      Dashboard::CacheInvalidator.invalidate!(@user)
      progress
    end

    private

    def complete_lesson
      Progress::LessonCompleter.new(user: @user, lesson: @lesson).call
    end
  end
end