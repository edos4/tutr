module Api
  module V1
    class AnswersController < ApplicationController
      before_action :authenticate_user!
      before_action :set_course
      before_action :set_course_module
      before_action :set_lesson
      before_action :set_question

      def create
        result, selected_choice = evaluate_answer
        answer = record_answer!(result, selected_choice)
        update_skill_profile!(answer)
        track_weakness!(result)
        update_progress!(result)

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

      def evaluate_answer
        if @question.mcq?
          evaluator = Assessments::AnswerEvaluator.new(question_id: @question.id, choice_id: answer_params[:choice_id])
          [evaluator.call, evaluator.selected_choice]
        else
          coding_question = @question.coding_question
          result = Assessments::CodeOutputEvaluator.new(
            coding_question_id: coding_question.id,
            answer_text: answer_params[:answer_text]
          ).call.merge(explanation: @question.explanation)
          [result, nil]
        end
      end

      def record_answer!(result, selected_choice)
        Answer.create!(
          user: current_user,
          question: @question,
          choice: selected_choice,
          answer_text: answer_params[:answer_text],
          is_correct: result.fetch(:correct),
          answered_at: Time.current
        )
      end

      def update_skill_profile!(answer)
        Adaptive::SkillAssessor.new(
          user: current_user,
          question: @question,
          correct: answer.is_correct,
          answered_at: answer.answered_at
        ).call
      end

      def update_progress!(result)
        progress = current_user.lesson_progresses.find_or_initialize_by(lesson: @lesson)
        progress.started_at ||= Time.current
        progress.status = :in_progress if progress.not_started?
        progress.due_at ||= Progress::Initializer.due_at_for(Time.current, @lesson)
        if progress.changed?
          progress.save!
          Dashboard::CacheInvalidator.invalidate!(current_user)
        end

        return unless result.fetch(:correct)

        Progress::LessonCompleter.new(user: current_user, lesson: @lesson).call if lesson_completed_by_answers?
      end

      def track_weakness!(result)
        return if result.fetch(:correct)

        weakness = Progress::WeaknessTracker.new(user: current_user, question: @question).call
        return unless weakness.error_count >= remediation_threshold
        return unless (weakness.error_count % remediation_threshold).zero?

        Ai::RemediationEngine.mark_in_progress(user_id: current_user.id, topic: weakness.topic)
        Ai::RemediateWeaknessJob.perform_later(current_user.id, weakness.topic)
      end

      def remediation_threshold
        RemediationConfig.threshold
      end

      def lesson_completed_by_answers?
        question_ids = @lesson.questions.order(:id).pluck(:id)
        return false if question_ids.empty?

        question_ids.all? do |question_id|
          current_user.answers.where(question_id: question_id, is_correct: true).exists?
        end
      end
    end
  end
end