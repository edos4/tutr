module Api
  module V1
    class AnswersController < ApplicationController
      before_action :authenticate_user!
      before_action :set_course
      before_action :set_course_module
      before_action :set_lesson
      before_action :set_question

      def create
        result = if @question.mcq?
                   Assessments::AnswerEvaluator.new(question_id: @question.id, choice_id: answer_params[:choice_id]).call
                 else
                   coding_question = @lesson.coding_questions.first
                   evaluator_result = Assessments::CodeOutputEvaluator.new(
                     coding_question_id: coding_question.id,
                     answer_text: answer_params[:answer_text]
                   ).call
                   evaluator_result.merge(explanation: @question.explanation)
                 end

        render json: result, status: :ok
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