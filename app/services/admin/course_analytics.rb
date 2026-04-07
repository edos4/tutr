module Admin
  class CourseAnalytics
    def initialize(course:)
      @course = course
    end

    def call
      {
        course: {
          id: @course.id,
          title: @course.title
        },
        enrollment_count: enrollments.count,
        completion_rate: completion_rate,
        average_days_to_complete: average_days_to_complete,
        behind_schedule_count: enrollments.count(&:behind_schedule),
        lesson_drop_off: lesson_drop_off,
        weakness_hotspots: weakness_hotspots,
        ai_usage: ai_usage
      }
    end

    def summary
      data = call
      drop_off = data[:lesson_drop_off].max_by { |entry| entry[:drop_rate] } || { lesson_id: nil, title: nil, drop_rate: 0.0 }

      {
        id: @course.id,
        title: @course.title,
        enrollment_count: data[:enrollment_count],
        completion_rate: data[:completion_rate],
        drop_off_lesson: {
          id: drop_off[:lesson_id],
          title: drop_off[:title],
          drop_rate: drop_off[:drop_rate]
        }
      }
    end

    private

    def enrollments
      @enrollments ||= @course.enrollments.includes(:user).to_a
    end

    def lesson_progresses
      @lesson_progresses ||= LessonProgress.includes(:user, :lesson).where(lesson_id: lesson_ids).to_a
    end

    def lesson_ids
      @lesson_ids ||= @course.lessons.pluck(:id)
    end

    def completion_rate
      return 0.0 if enrollments.empty?

      completed_users = enrollments.count do |enrollment|
        Progress::CompletionCalculator.new(user: enrollment.user, course: @course).call == 100
      end

      ((completed_users.to_f / enrollments.count) * 100).round(1)
    end

    def average_days_to_complete
      completed_days = enrollments.filter_map do |enrollment|
        next unless Progress::CompletionCalculator.new(user: enrollment.user, course: @course).call == 100

        latest_completion = lesson_progresses.select { |progress| progress.user_id == enrollment.user_id && progress.completed_at.present? }.max_by(&:completed_at)&.completed_at
        next if latest_completion.nil?

        (latest_completion.to_date - enrollment.enrolled_at.to_date).to_i
      end

      return 0 if completed_days.empty?

      (completed_days.sum.to_f / completed_days.size).round
    end

    def lesson_drop_off
      lessons = @course.lessons.order(:position)
      lessons.map do |lesson|
        progresses = lesson_progresses.select { |progress| progress.lesson_id == lesson.id }
        started = progresses.count { |progress| !progress.not_started? }
        completed = progresses.count(&:completed?)
        drop_rate = started.zero? ? 0.0 : (((started - completed).to_f / started) * 100).round(1)

        {
          lesson_id: lesson.id,
          title: lesson.title,
          started: started,
          completed: completed,
          drop_rate: drop_rate
        }
      end
    end

    def weakness_hotspots
      topics = @course.lessons.includes(:questions).flat_map { |lesson| lesson.questions.map(&:topic) }.uniq
      StudentWeakness.where(topic: topics)
                     .group(:topic)
                     .sum(:error_count)
                     .sort_by { |_topic, total| -total }
                     .map do |topic, total|
        { topic: topic, total_errors_across_students: total }
      end
    end

    def ai_usage
      topics = @course.lessons.includes(:questions).flat_map { |lesson| lesson.questions.map(&:topic) }.uniq
      {
        curriculum_generations: AiContent.where(content_type: :curriculum).where('cache_key LIKE ?', "curriculum:course:#{@course.id}:%").count,
        remediations_triggered: AiContent.where(content_type: :remediation).select { |content| topics.include?(content.metadata['topic'] || content.metadata[:topic]) }.count,
        tutor_interactions: defined?(AiTutorLog) && AiTutorLog.table_exists? ? AiTutorLog.where(lesson_id: lesson_ids).count : 0
      }
    end
  end
end