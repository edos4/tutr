module Progress
  class WeaknessAggregator
    def initialize(user:, course_id: nil)
      @user = user
      @course_id = course_id
    end

    def call
      weaknesses = @user.student_weaknesses.order(error_count: :desc, last_triggered_at: :desc)
      return weaknesses unless @course_id.present?

      topic_scope = Question.joins(lesson: { course_module: :course })
                            .where(course_modules: { course_id: @course_id })
                            .distinct
                            .pluck(:topic)

      weaknesses.where(topic: topic_scope)
    end
  end
end