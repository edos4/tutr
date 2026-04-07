module Admin
  class CourseAnalytics
    CACHE_TTL = 15.minutes

    def initialize(course:)
      @course = course
    end

    def call
      Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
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
      @enrollments ||= @course.enrollments.to_a
    end

    def lesson_progresses
      @lesson_progresses ||= LessonProgress.where(lesson_id: lesson_ids).to_a
    end

    def lesson_ids
      @lesson_ids ||= course_lessons.map(&:id)
    end

    def course_lessons
      @course_lessons ||= @course.lessons.includes(:questions).order(:position, :id).to_a
    end

    def progresses_by_user_id
      @progresses_by_user_id ||= lesson_progresses.group_by(&:user_id)
    end

    def completion_rate
      return 0.0 if enrollments.empty?

      completed_users = enrollments.count do |enrollment|
        completion_percentage_for(enrollment.user_id) == 100
      end

      ((completed_users.to_f / enrollments.count) * 100).round(1)
    end

    def average_days_to_complete
      completed_days = enrollments.filter_map do |enrollment|
        next unless completion_percentage_for(enrollment.user_id) == 100

        latest_completion = progresses_by_user_id.fetch(enrollment.user_id, []).select { |progress| progress.completed_at.present? }.max_by(&:completed_at)&.completed_at
        next if latest_completion.nil?

        (latest_completion.to_date - enrollment.enrolled_at.to_date).to_i
      end

      return 0 if completed_days.empty?

      (completed_days.sum.to_f / completed_days.size).round
    end

    def lesson_drop_off
      course_lessons.map do |lesson|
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
      topics = course_lessons.flat_map { |lesson| lesson.questions.map(&:topic) }.uniq
      return [] if topics.empty?

      StudentWeakness.where(topic: topics)
                     .group(:topic)
                     .sum(:error_count)
                     .sort_by { |_topic, total| -total }
                     .map do |topic, total|
        { topic: topic, total_errors_across_students: total }
      end
    end

    def ai_usage
      topics = course_lessons.flat_map { |lesson| lesson.questions.map(&:topic) }.uniq
      ai_contents = AiContent.where(content_type: %i[curriculum remediation])
      ai_contents = ai_contents.where(
        "cache_key LIKE :curriculum_key OR metadata ->> 'topic' IN (:topics)",
        curriculum_key: "curriculum:course:#{@course.id}:%",
        topics: topics.presence || ['__none__']
      )

      {
        curriculum_generations: ai_contents.count { |content| content.curriculum? },
        remediations_triggered: ai_contents.count { |content| content.remediation? && topics.include?(content.metadata['topic'] || content.metadata[:topic]) },
        tutor_interactions: defined?(AiTutorLog) && AiTutorLog.table_exists? ? AiTutorLog.where(lesson_id: lesson_ids).count : 0
      }
    end

    def completion_percentage_for(user_id)
      progresses = progresses_by_user_id.fetch(user_id, [])
      skipped_ids = progresses.select(&:skipped?).map(&:lesson_id)
      denominator = lesson_ids - skipped_ids
      return 0 if denominator.empty?

      completed_count = progresses.count { |progress| progress.completed? && denominator.include?(progress.lesson_id) }
      ((completed_count.to_f / denominator.size) * 100).round
    end

    def cache_key
      "analytics:course:#{@course.id}"
    end
  end
end