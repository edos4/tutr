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
    current_auth_token
  end

  def enrolled_lessons
    current_user.enrolled_courses
                .includes(course_modules: :lessons)
                .order(:id)
                .flat_map do |course|
      course.course_modules.flat_map do |course_module|
        course_module.lessons.map { |lesson| [lesson, course] }
      end
    end
  end
end