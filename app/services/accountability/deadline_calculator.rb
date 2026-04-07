module Accountability
  class DeadlineCalculator
    def initialize(enrollment:, lesson: nil, course: nil)
      @enrollment = enrollment
      @lesson = lesson
      @course = course || enrollment.course
    end

    def call
      return due_at_for(@lesson) if @lesson.present?

      @course.lessons.each_with_object({}) do |lesson, deadlines|
        due_at = due_at_for(lesson)
        deadlines[lesson.id] = due_at if due_at.present?
      end
    end

    private

    def due_at_for(lesson)
      return nil if lesson.due_offset_days.nil?

      @enrollment.enrolled_at + lesson.due_offset_days.days
    end
  end
end