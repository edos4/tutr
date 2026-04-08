module Dashboard
  class RecentActivityFeed
    WINDOW = 7.days

    def initialize(user:, lesson_progresses: nil, answers: nil, lessons_by_id: nil, questions_by_id: nil, lesson_course_ids: nil, course_titles_by_id: nil)
      @user = user
      @lesson_progresses = lesson_progresses
      @answers = answers
      @lessons_by_id = lessons_by_id
      @questions_by_id = questions_by_id
      @lesson_course_ids = lesson_course_ids
      @course_titles_by_id = course_titles_by_id
    end

    def call
      (lesson_activities + answer_activities).sort_by { |activity| -(timestamp_for(activity).to_i) }
    end

    private

    def lesson_activities
       lesson_progress_scope
         .select { |progress| progress.completed_at.present? && progress.completed_at >= WINDOW.ago }
           .map do |progress|
        lesson = lesson_for(progress.lesson_id)
        {
          type: 'lesson_completed',
          lesson_title: lesson.title,
          course_title: course_title_for_lesson(lesson.id),
          completed_at: progress.completed_at
        }
      end
    end

    def answer_activities
       answer_scope
         .select { |answer| answer.answered_at >= WINDOW.ago }
           .map do |answer|
        question = question_for(answer.question_id)
        lesson = lesson_for(question.lesson_id)
        {
          type: 'question_answered',
          correct: answer.is_correct,
          topic: question.topic,
          lesson_title: lesson.title,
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

    def lesson_for(lesson_id)
      @lessons_by_id&.fetch(lesson_id) { nil } || Lesson.find(lesson_id)
    end

    def question_for(question_id)
      @questions_by_id&.fetch(question_id) { nil } || Question.includes(lesson: { course_module: :course }).find(question_id)
    end

    def course_title_for_lesson(lesson_id)
      course_id = @lesson_course_ids&.[](lesson_id)
      return @course_titles_by_id[course_id] if course_id.present? && @course_titles_by_id.present?

      lesson_for(lesson_id).course_module.course.title
    end
  end
end