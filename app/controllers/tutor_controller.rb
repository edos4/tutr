class TutorController < DashboardController
  helper_method :api_bearer_token

  before_action :authenticate_user!

  def show
    @usage = Ai::TutorRateLimiter.new(user: current_user).call
    @history = current_user.ai_tutor_logs.includes(:lesson).order(created_at: :desc).limit(10)
    @lesson_options = enrolled_lessons
    render :show
  end

  private

  def api_bearer_token
    bearer_token
  end

  def enrolled_lessons
    current_user.enrollments
                .includes(course: { course_modules: :lessons })
                .flat_map do |enrollment|
      enrollment.course.course_modules.flat_map(&:lessons).map do |lesson|
        [lesson, enrollment.course]
      end
    end
                .sort_by { |lesson, _course| [lesson.course_module.course_id, lesson.position, lesson.id] }
  end
end