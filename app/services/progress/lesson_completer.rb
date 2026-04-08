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
      Dashboard::CacheInvalidator.invalidate!(@user)
      Accountability::StreakTracker.new(user: @user).call(completed_on: progress.completed_at.to_date)
      queue_certificate_if_course_completed
      progress
    end

    private

    def queue_certificate_if_course_completed
      course = @lesson.course_module.course
      return unless Progress::CompletionCalculator.new(user: @user, course: course).call == 100

      certificate = Certificates::Issuer.new(user: @user, course: course).prepare!
      Certificates::IssueCertificateJob.perform_later(certificate.id) unless certificate.issued?
    rescue Certificates::Issuer::IssuanceError
      nil
    end
  end
end