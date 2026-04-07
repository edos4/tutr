module Adaptive
  class DifficultyEngine
    def initialize(user:, lesson:)
      @user = user
      @lesson = lesson
    end

    def call
      answers = scoped_answers
      recommendation = recommendation_for(answers)
      original_difficulty = @lesson.course_module.course.difficulty
      adjusted_difficulty = adjusted_difficulty_for(original_difficulty, recommendation[:direction])

      if recommendation[:direction] != 'steady' && should_record_adjustment?(adjusted_difficulty, recommendation[:reason])
        DifficultyAdjustment.create!(
          user: @user,
          lesson: @lesson,
          original_difficulty: original_difficulty,
          adjusted_difficulty: adjusted_difficulty,
          reason: recommendation[:reason],
          adjusted_at: Time.current
        )
      end

      {
        recommendation: recommendation[:direction],
        original_difficulty: original_difficulty,
        adjusted_difficulty: adjusted_difficulty,
        reason: recommendation[:reason],
        accuracy: recommendation[:accuracy],
        answers_considered: answers.count
      }
    end

    private

    def scoped_answers
      @user.answers.joins(:question)
           .where(questions: { topic: @lesson.questions.select(:topic) })
           .order(answered_at: :desc)
           .limit(10)
    end

    def recommendation_for(answers)
      return { direction: 'steady', reason: 'Not enough answer history yet', accuracy: nil } if answers.empty?

      accuracy = (answers.count(&:is_correct).to_f / answers.size).round(2)
      if accuracy >= 0.9
        { direction: 'harder', reason: 'Recent accuracy is above 90%', accuracy: accuracy }
      elsif answers.size >= 5 && accuracy < 0.5
        { direction: 'easier', reason: 'Recent accuracy is below 50% across at least 5 answers', accuracy: accuracy }
      else
        { direction: 'steady', reason: 'Current performance supports keeping the same difficulty', accuracy: accuracy }
      end
    end

    def adjusted_difficulty_for(original_difficulty, direction)
      order = %w[beginner intermediate advanced]
      index = order.index(original_difficulty) || 0

      case direction
      when 'harder'
        order[[index + 1, order.length - 1].min]
      when 'easier'
        order[[index - 1, 0].max]
      else
        original_difficulty
      end
    end

    def should_record_adjustment?(adjusted_difficulty, reason)
      latest = @user.difficulty_adjustments.where(lesson: @lesson).order(adjusted_at: :desc).first
      latest.nil? || latest.adjusted_difficulty != adjusted_difficulty || latest.reason != reason
    end
  end
end