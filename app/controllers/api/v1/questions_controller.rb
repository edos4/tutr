module Api
  module V1
    class QuestionsController < ApplicationController
      before_action :set_course
      before_action :set_course_module
      before_action :set_lesson
      before_action :set_question, only: %i[show update destroy]
      before_action :authenticate_user!, except: %i[index show]
      before_action :authorize_course_management!, except: %i[index show]

      def index
        authorize_curriculum_view!
        return if performed?

        render json: { questions: @lesson.questions.order(:position, :id).map { |question| question_payload(question) } }
      end

      def show
        authorize_curriculum_view!
        return if performed?

        render json: { question: question_payload(@question) }
      end

      def create
        question = @lesson.questions.build(question_params)
        assign_choices(question)
        question.save!

        render json: { question: question_payload(question, include_correct: true) }, status: :created
      end

      def update
        @question.assign_attributes(question_params)
        assign_choices(@question) if params[:choices].present?
        @question.save!

        render json: { question: question_payload(@question, include_correct: true) }, status: :ok
      end

      def destroy
        @question.destroy!
        head :no_content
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
        @question = @lesson.questions.find(params[:id])
      end

      def question_params
        params.require(:question).permit(:body, :question_type, :topic, :position, :explanation)
      end

      def assign_choices(question)
        return unless params[:choices].present?

        question.choices.destroy_all if question.persisted?
        question.choices.target.clear

        params.require(:choices).each do |choice_params|
          permitted = choice_params.is_a?(ActionController::Parameters) ? choice_params.permit(:body, :is_correct) : ActionController::Parameters.new(choice_params.to_h).permit(:body, :is_correct)
          question.choices.build(permitted)
        end
      end

      def authorize_course_management!
        return if current_user.can_manage_course?(@course)

        render_forbidden('You are not authorized to manage lesson questions')
      end

      def authorize_curriculum_view!
        return if @course.published? || current_user&.can_manage_course?(@course)

        render_forbidden('You are not authorized to view lesson questions')
      end

      def question_payload(question, include_correct: management_view?)
        {
          id: question.id,
          lesson_id: question.lesson_id,
          body: question.body,
          question_type: question.question_type,
          topic: question.topic,
          explanation: question.explanation,
          position: question.position,
          choices: question.choices.map do |choice|
            payload = {
              id: choice.id,
              body: choice.body
            }
            payload[:is_correct] = choice.is_correct if include_correct
            payload
          end
        }
      end

      def management_view?
        current_user&.can_manage_course?(@course)
      end
    end
  end
end