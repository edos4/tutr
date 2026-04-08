class LessonAnswersController < ActionController::Base
  include HtmlTokenAuthentication

  layout 'application'

  before_action :authenticate_user!
  before_action :set_course
  before_action :set_lesson
  before_action :set_question

  def create
    access_result = Enrollments::AccessChecker.new(user: current_user, lesson: @lesson).call
    return redirect_to course_path(@course), alert: access_result[:reason] unless access_result[:accessible]

    submission = Assessments::AnswerSubmission.new(
      user: current_user,
      lesson: @lesson,
      question: @question,
      choice_id: answer_params[:choice_id],
      answer_text: answer_params[:answer_text]
    ).call

    notice = if submission.dig(:result, :correct)
               'Answer submitted. Correct.'
             else
               'Answer submitted. Review the explanation and try again.'
             end

    redirect_to course_lesson_path(@course, @lesson, anchor: "question-#{@question.id}"), notice: notice
  rescue ActiveRecord::RecordInvalid => error
    redirect_to course_lesson_path(@course, @lesson, anchor: "question-#{@question.id}"), alert: error.record.errors.full_messages.to_sentence
  rescue ActiveRecord::RecordNotFound => error
    redirect_to course_lesson_path(@course, @lesson, anchor: "question-#{@question.id}"), alert: error.message
  end

  private

  def set_course
    @course = Course.includes(course_modules: { lessons: { questions: :choices } }).find(params[:course_id])
    return if @course.published? || current_user&.can_manage_course?(@course)

    raise ActiveRecord::RecordNotFound, 'Course not found'
  end

  def set_lesson
    @lesson = @course.lessons.find(params[:lesson_id])
  end

  def set_question
    @question = @lesson.questions.find(params[:id])
  end

  def answer_params
    params.permit(:choice_id, :answer_text)
  end
end