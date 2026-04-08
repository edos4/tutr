module Assessments
  class AnswerSubmission
    def initialize(user:, lesson:, question:, choice_id: nil, answer_text: nil, answered_at: Time.current)
      @user = user
      @lesson = lesson
      @question = question
      @choice_id = choice_id
      @answer_text = answer_text
      @answered_at = answered_at
    end

    def call
      result, selected_choice = evaluate_answer
      answer = record_answer!(result, selected_choice)
      update_skill_profile!(answer)
      track_weakness!(result)
      update_progress!(result)

      {
        answer: answer,
        result: result
      }
    end

    private

    def evaluate_answer
      if @question.mcq?
        evaluator = Assessments::AnswerEvaluator.new(question_id: @question.id, choice_id: @choice_id)
        [evaluator.call, evaluator.selected_choice]
      else
        coding_question = @question.coding_question
        raise ActiveRecord::RecordNotFound, 'Coding question not found' if coding_question.nil?

        result = Assessments::CodeOutputEvaluator.new(
          coding_question_id: coding_question.id,
          answer_text: @answer_text
        ).call.merge(explanation: @question.explanation)

        [result, nil]
      end
    end

    def record_answer!(result, selected_choice)
      Answer.create!(
        user: @user,
        question: @question,
        choice: selected_choice,
        answer_text: @answer_text,
        is_correct: result.fetch(:correct),
        answered_at: @answered_at
      )
    end

    def update_skill_profile!(answer)
      Adaptive::SkillAssessor.new(
        user: @user,
        question: @question,
        correct: answer.is_correct,
        answered_at: answer.answered_at
      ).call
    end

    def update_progress!(result)
      progress = @user.lesson_progresses.find_or_initialize_by(lesson: @lesson)
      progress.started_at ||= @answered_at
      progress.status = :in_progress if progress.not_started?
      progress.due_at ||= Progress::Initializer.due_at_for(@answered_at, @lesson)

      if progress.changed?
        progress.save!
        Dashboard::CacheInvalidator.invalidate!(@user)
      end

      return unless result.fetch(:correct)

      Progress::LessonCompleter.new(user: @user, lesson: @lesson).call if lesson_completed_by_answers?
    end

    def track_weakness!(result)
      return if result.fetch(:correct)

      weakness = Progress::WeaknessTracker.new(user: @user, question: @question).call
      return unless weakness.error_count >= remediation_threshold
      return unless (weakness.error_count % remediation_threshold).zero?

      Ai::RemediationEngine.mark_in_progress(user_id: @user.id, topic: weakness.topic)
      Ai::RemediateWeaknessJob.perform_later(@user.id, weakness.topic)
    end

    def remediation_threshold
      RemediationConfig.threshold
    end

    def lesson_completed_by_answers?
      question_ids = @lesson.questions.order(:id).pluck(:id)
      return false if question_ids.empty?

      question_ids.all? do |question_id|
        @user.answers.where(question_id: question_id, is_correct: true).exists?
      end
    end
  end
end