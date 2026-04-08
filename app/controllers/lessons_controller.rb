class LessonsController < ActionController::Base
  include HtmlTokenAuthentication

  layout 'application'

  before_action :set_course
  before_action :set_lesson
  before_action :authenticate_user!, only: :update_progress

  def show
    access_result = Enrollments::AccessChecker.new(user: current_user, course: @course, lesson: @lesson).call
    return redirect_to course_path(@course), alert: access_result[:reason] unless access_result[:accessible]

    @progress = current_user&.lesson_progresses&.find_by(lesson: @lesson)
    @ordered_lessons = ordered_lessons
    @previous_lesson, @next_lesson = surrounding_lessons
    @questions = Question.includes(:choices).where(lesson_id: @lesson.id).order(:position, :id)
    @latest_answers_by_question = latest_answers_by_question
  end

  def update_progress
    access_result = Enrollments::AccessChecker.new(user: current_user, course: @course, lesson: @lesson).call
    return redirect_to course_path(@course), alert: access_result[:reason] unless access_result[:accessible]

    Progress::StatusUpdater.new(user: current_user, lesson: @lesson, status: progress_params.fetch(:status)).call
    redirect_to course_lesson_path(@course, @lesson), notice: 'Progress updated.'
  rescue ActiveRecord::RecordInvalid => error
    redirect_to course_lesson_path(@course, @lesson), alert: error.record.errors.full_messages.to_sentence
  end

  private

  def set_course
    @course = Course.find(params[:course_id])
    return if @course.published? || current_user&.can_manage_course?(@course)

    raise ActiveRecord::RecordNotFound, 'Course not found'
  end

  def set_lesson
    @lesson = @course.lessons.find(params[:id])
  end

  def ordered_lessons
    @ordered_lessons ||= @course.lessons.joins(:course_module)
                              .order('course_modules.position ASC, lessons.position ASC, lessons.id ASC')
                              .to_a
  end

  def progress_params
    params.require(:progress).permit(:status)
  end

  def latest_answers_by_question
    return {} if current_user.blank?

    current_user.answers
      .includes(:choice)
      .where(question_id: @questions.map(&:id))
      .order(answered_at: :desc, id: :desc)
      .group_by(&:question_id)
      .transform_values(&:first)
  end

  def surrounding_lessons
    index = @ordered_lessons.index(@lesson)
    [index&.positive? ? @ordered_lessons[index - 1] : nil, index.present? ? @ordered_lessons[index + 1] : nil]
  end
end