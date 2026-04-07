module Admin
  class StudentDetail
    def initialize(student:)
      @student = student
    end

    def call
      {
        student: {
          id: @student.id,
          email: @student.email,
          plan: @student.plan,
          role: @student.role
        },
        progress: @student.enrollments.includes(:course).map do |enrollment|
          {
            course_id: enrollment.course_id,
            course_title: enrollment.course.title,
            progress_percentage: Progress::CompletionCalculator.new(user: @student, course: enrollment.course).call,
            behind_schedule: enrollment.behind_schedule
          }
        end,
        weaknesses: @student.student_weaknesses.order(error_count: :desc).map do |weakness|
          {
            topic: weakness.topic,
            error_count: weakness.error_count,
            last_triggered_at: weakness.last_triggered_at
          }
        end,
        overdue_lessons: @student.lesson_progresses.includes(:lesson).overdue.map do |progress|
          {
            lesson_id: progress.lesson_id,
            lesson_title: progress.lesson.title,
            due_at: progress.due_at
          }
        end,
        answer_history: @student.answers.includes(question: :lesson).order(answered_at: :desc).limit(20).map do |answer|
          {
            question_id: answer.question_id,
            lesson_title: answer.question.lesson.title,
            topic: answer.question.topic,
            correct: answer.is_correct,
            answered_at: answer.answered_at
          }
        end,
        tutor_usage: defined?(AiTutorLog) && AiTutorLog.table_exists? ? AiTutorLog.where(user: @student).count : 0
      }
    end
  end
end