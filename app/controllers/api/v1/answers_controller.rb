module Api
  module V1
    class AnswersController < ApplicationController
      before_action :authenticate_user!
      before_action :set_course
      before_action :set_course_module
      before_action :set_lesson
      before_action :set_question

      def create
        submission = Assessments::AnswerSubmission.new(
          user: current_user,
          lesson: @lesson,
          question: @question,
          choice_id: answer_params[:choice_id],
          answer_text: answer_params[:answer_text]
        ).call

        render json: submission.fetch(:result), status: :ok
      end

      private

      def set_course
        @course = Course.find(params[:course_id])
      end

      def set_course_module
        @course_module = @course.course_modules.find(params[:module_id] || params[:course_module_id])
      end

      def set_lesson
        @lesson = @course_module.lessons.find(params[:lesson_id])
      end

      def set_question
        @question = @lesson.questions.find(params[:id] || params[:question_id])
      end

      def answer_params
        params.permit(:choice_id, :answer_text)
      end
    end
  end
end