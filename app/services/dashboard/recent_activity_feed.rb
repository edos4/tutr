module Dashboard
  class RecentActivityFeed
    WINDOW = 7.days

    def initialize(user:, lesson_progresses: nil, answers: nil)
      @user = user
      @lesson_progresses = lesson_progresses
      @answers = answers
    end

    def call
      (lesson_activities + answer_activities).sort_by { |activity| -(timestamp_for(activity).to_i) }
    end

    private

    def lesson_activities
       lesson_progress_scope
         .select { |progress| progress.completed_at.present? && progress.completed_at >= WINDOW.ago }
           .map do |progress|
        {
          type: 'lesson_completed',
          lesson_title: progress.lesson.title,
          course_title: progress.lesson.course_module.course.title,
          completed_at: progress.completed_at
        }
      end
    end

    def answer_activities
       answer_scope
         .select { |answer| answer.answered_at >= WINDOW.ago }
           .map do |answer|
        {
          type: 'question_answered',
          correct: answer.is_correct,
          topic: answer.question.topic,
          lesson_title: answer.question.lesson.title,
          answered_at: answer.answered_at
        }
      end
    end

    def timestamp_for(activity)
      activity[:completed_at] || activity[:answered_at]
    end

    def lesson_progress_scope
      @lesson_progresses || @user.lesson_progresses.includes(lesson: { course_module: :course }).to_a
    end

    def answer_scope
      @answers || @user.answers.includes(question: { lesson: { course_module: :course } }).to_a
    end
  end
end