module Progress
  class Initializer
    def initialize(enrollment:)
      @enrollment = enrollment
    end

    def call
      @enrollment.course.lessons.find_each do |lesson|
        LessonProgress.find_or_create_by!(user: @enrollment.user, lesson: lesson) do |progress|
          progress.status = :not_started
          progress.due_at = self.class.due_at_for(@enrollment.enrolled_at, lesson)
        end
      end
    end

    def self.due_at_for(enrolled_at, lesson)
      enrolled_at + lesson.due_offset_days.days
    end
  end
end