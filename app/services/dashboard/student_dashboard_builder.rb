module Dashboard
  class StudentDashboardBuilder
    CACHE_TTL = 5.minutes

    def self.cache_key_for(user)
      "dashboard:user:#{user.id}"
    end

    def initialize(user:)
      @user = user
    end

    def call
      Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
        preload_collections

        {
          user: user_payload,
          enrollments: enrollment_payloads,
          weaknesses: weakness_payloads,
          recent_activity: Dashboard::RecentActivityFeed.new(user: @user, lesson_progresses: @lesson_progresses, answers: @answers).call
        }
      end
    end

    private

    def user_payload
      streak = @user.streak
      {
        name: @user.email.split('@').first,
        plan: @user.plan,
        current_streak: streak&.current_streak || 0,
        longest_streak: streak&.longest_streak || 0
      }
    end

    def enrollment_payloads
      grouped_progresses = progresses_by_course

      enrollments.map do |enrollment|
        course = enrollment.course
        course_lessons = course.course_modules.flat_map(&:lessons).sort_by(&:position)
        progress_records = grouped_progresses.fetch(course.id, [])
        progress_by_lesson_id = progress_records.index_by(&:lesson_id)
        skipped_ids = progress_records.select(&:skipped?).map(&:lesson_id)
        denominator = course_lessons.reject { |lesson| skipped_ids.include?(lesson.id) }
        completed_count = progress_records.count(&:completed?)
        progress_percentage = denominator.empty? ? 0 : ((completed_count.to_f / denominator.size) * 100).round
        overdue_progresses = progress_records.select { |progress| progress.due_at.present? && progress.due_at < Time.current && !progress.completed? }
        remaining_count = [course_lessons.size - completed_count, 0].max
        days_behind = overdue_progresses.any? ? (Date.current - overdue_progresses.min_by(&:due_at).due_at.to_date).to_i : 0
        projected_completion_date = projected_completion_date_for(enrollment: enrollment, remaining_count: remaining_count, completed_count: completed_count)
        next_lesson = course_lessons.find do |lesson|
          progress = progress_by_lesson_id[lesson.id]
          progress.nil? || (!progress.completed? && !progress.skipped?)
        end

        {
          course: {
            id: course.id,
            title: course.title,
            outcome: course.outcome
          },
          progress_percentage: progress_percentage,
          behind_schedule: enrollment.behind_schedule,
          overdue_lessons: overdue_progresses.size,
          days_behind: days_behind,
          projected_completion_date: projected_completion_date,
          next_lesson: next_lesson && {
            id: next_lesson.id,
            title: next_lesson.title,
            due_at: progress_by_lesson_id[next_lesson.id]&.due_at
          }
        }
      end
    end

    def weakness_payloads
      weaknesses.map do |weakness|
        {
          topic: weakness.topic,
          error_count: weakness.error_count,
          remediation_available: remediation_available?(weakness)
        }
      end
    end

    def remediation_available?(weakness)
      cache_key = Ai::RemediationEngine.cache_key_for(user_id: @user.id, topic: weakness.topic, error_count: weakness.error_count)
      @available_remediation_cache_keys.include?(cache_key)
    end

    def enrollments
      @enrollments ||= @user.enrollments.includes(course: { course_modules: :lessons }).order(enrolled_at: :desc)
    end

    def progresses_by_course
      @progresses_by_course ||= begin
        course_ids = enrollments.map(&:course_id)
        @lesson_progresses
          .select { |progress| course_ids.include?(progress.lesson.course_module.course_id) }
          .sort_by { |progress| [progress.lesson.course_module.course_id, progress.lesson.position] }
          .group_by { |progress| progress.lesson.course_module.course_id }
      end
    end

    def weaknesses
      @weaknesses ||= @user.student_weaknesses.order(error_count: :desc, last_triggered_at: :desc).to_a
    end

    def preload_collections
      return if defined?(@dashboard_preloaded)

      @lesson_progresses = @user.lesson_progresses.includes(lesson: { course_module: :course }).to_a
      @answers = @user.answers.includes(question: { lesson: { course_module: :course } }).to_a
      @available_remediation_cache_keys = AiContent.where(cache_key: remediation_cache_keys, content_type: :remediation).pluck(:cache_key).to_set
      @dashboard_preloaded = true
    end

    def remediation_cache_keys
      weaknesses.map do |weakness|
        Ai::RemediationEngine.cache_key_for(user_id: @user.id, topic: weakness.topic, error_count: weakness.error_count)
      end
    end

    def projected_completion_date_for(enrollment:, remaining_count:, completed_count:)
      return Date.current if remaining_count.zero?

      elapsed_days = [(Date.current - enrollment.enrolled_at.to_date).to_i, 1].max
      pace = completed_count.to_f / elapsed_days
      projected_days = pace.positive? ? (remaining_count / pace).ceil : remaining_count
      Date.current + projected_days
    end

    def cache_key
      self.class.cache_key_for(@user)
    end
  end
end