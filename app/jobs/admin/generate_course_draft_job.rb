module Admin
  class GenerateCourseDraftJob < ApplicationJob
    queue_as :default

    LOCK_NAMESPACE = 42_105

    class << self
      def generation_active?(course_id)
        lock_active?(course_id) || queued?(course_id)
      end

      def lock_active?(course_id)
        connection = ActiveRecord::Base.connection
        acquired_lock = advisory_lock(connection, course_id)

        return true unless acquired_lock

        advisory_unlock(connection, course_id)
        false
      end

      private

      def queued?(course_id)
        SolidQueue::Job.where(class_name: GenerateCourseDraftJob.name)
                       .where(finished_at: nil)
                       .where('arguments LIKE ?', arguments_pattern(course_id))
                       .exists?
      end

      def arguments_pattern(course_id)
        "%\"arguments\":[#{course_id},%"
      end

      def advisory_lock(connection, course_id)
        connection.select_value(lock_sql('pg_try_advisory_lock', course_id))
      end

      def advisory_unlock(connection, course_id)
        connection.select_value(lock_sql('pg_advisory_unlock', course_id))
      end

      def lock_sql(function_name, course_id)
        ActiveRecord::Base.send(
          :sanitize_sql_array,
          ["SELECT #{function_name}(?, ?)", LOCK_NAMESPACE, course_id]
        )
      end
    end

    retry_on StandardError, attempts: 3 do |job, error|
      course = Course.find_by(id: job.arguments.first)
      course&.update!(generation_status: :failed)
      Rails.logger.error("GenerateCourseDraftJob exhausted retries for course #{job.arguments.first}: #{error.message}")
    end

    def perform(course_id, actor_id)
      acquired_lock = false
      acquired_lock = acquire_lock(course_id)
      return unless acquired_lock

      course = Course.find(course_id)
      actor = User.find(actor_id)

      Admin::CourseDraftGenerator.new(course: course, actor: actor, mark_failed_on_error: false).call
    ensure
      release_lock(course_id) if acquired_lock
    end

    private

    def acquire_lock(course_id)
      self.class.send(:advisory_lock, ActiveRecord::Base.connection, course_id)
    end

    def release_lock(course_id)
      self.class.send(:advisory_unlock, ActiveRecord::Base.connection, course_id)
    end
  end
end