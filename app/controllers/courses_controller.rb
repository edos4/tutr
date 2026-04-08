class CoursesController < ActionController::Base
  include HtmlTokenAuthentication

  layout 'application'

  before_action :set_course, only: %i[show enroll]
  before_action :authenticate_user!, only: :enroll

  def index
    @courses = Course.published.includes(course_modules: :lessons).order(:id)
    @enrollments_by_course_id = current_user_enrollments.index_by(&:course_id)
    @progress_percentages_by_course_id = @enrollments_by_course_id.each_with_object({}) do |(course_id, _enrollment), progress_map|
      course = @courses.find { |record| record.id == course_id }
      progress_map[course_id] = Progress::CompletionCalculator.new(user: current_user, course: course).call if course.present?
    end
  end

  def show
    @enrollment = current_user_enrollments.find { |enrollment| enrollment.course_id == @course.id }
    @progress_by_lesson_id = current_user_progresses.index_by(&:lesson_id)
    @paid_access = paid_access?
    @progress_percentage = @enrollment.present? ? Progress::CompletionCalculator.new(user: current_user, course: @course).call : 0
    @course_outline = build_course_outline
    @next_lesson = next_lesson
  end

  def enroll
    Enrollments::Enroller.new(user: current_user, course: @course, params: enrollment_params).call
    redirect_to course_path(@course), notice: 'Enrollment started.'
  rescue Enrollments::Enroller::EnrollmentError => error
    redirect_to course_path(@course), alert: error.message
  end

  private

  def set_course
    @course = Course.includes(course_modules: :lessons).find(params[:id])
    return if @course.published? || current_user&.can_manage_course?(@course)

    raise ActiveRecord::RecordNotFound, 'Course not found'
  end

  def enrollment_params
    params.permit(:goal, :voucher_code)
  end

  def current_user_enrollments
    @current_user_enrollments ||= if current_user.present?
                                    current_user.enrollments.where(course: courses_for_current_request).to_a
                                  else
                                    []
                                  end
  end

  def current_user_progresses
    @current_user_progresses ||= if current_user.present?
                                   current_user.lesson_progresses.where(lesson: ordered_lessons).to_a
                                 else
                                   []
                                 end
  end

  def courses_for_current_request
    @courses || @course
  end

  def build_course_outline
    @course.course_modules.map do |course_module|
      {
        id: course_module.id,
        title: course_module.title,
        description: course_module.description,
        lessons: course_module.lessons.map do |lesson|
          progress = @progress_by_lesson_id[lesson.id]

          {
            id: lesson.id,
            title: lesson.title,
            is_preview: lesson.is_preview,
            accessible: lesson_accessible?(lesson),
            access_reason: lesson_access_reason(lesson),
            progress_status: progress&.status,
            due_at: progress&.due_at
          }
        end
      }
    end
  end

  def next_lesson
    ordered_lessons.detect do |lesson|
      next false unless lesson_accessible?(lesson)

      progress = @progress_by_lesson_id[lesson.id]
      progress.nil? || (!progress.completed? && !progress.skipped?)
    end
  end

  def ordered_lessons
    @ordered_lessons ||= @course.course_modules.flat_map(&:lessons)
  end

  def lesson_accessible?(lesson)
    return true if current_user&.can_manage_course?(@course)
    return true if lesson.is_preview?
    return false if current_user.nil?
    return false if @enrollment.nil?
    return false if @enrollment.paused? || @enrollment.dropped?

    @paid_access
  end

  def lesson_access_reason(lesson)
    return nil if lesson_accessible?(lesson)
    return 'Preview lesson' if lesson.is_preview?
    return 'Sign in to access this lesson' if current_user.nil?
    return 'Enroll in this course to continue' if @enrollment.nil?
    return 'Your enrollment is paused. Resume it to continue.' if @enrollment.paused? || @enrollment.dropped?

    'Upgrade your plan or purchase access to continue beyond preview lessons'
  end

  def paid_access?
    return false if current_user.nil? || @enrollment.nil?

    Billing::PlanEnforcer.new(user: current_user, course: @course, enrollment: @enrollment).call[:accessible]
  end
end