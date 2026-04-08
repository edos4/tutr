module Admin
  class CoursePublisher
    class NotAuthorizedError < StandardError; end
    class ValidationError < StandardError; end

    def initialize(course:, actor:)
      @course = course
      @actor = actor
    end

    def call
      raise NotAuthorizedError, 'You are not authorized to publish this course' unless @actor&.can_manage_course?(@course)

      validate_draft!

      ActiveRecord::Base.transaction do
        normalize_positions!
        @course.update!(published: true, generation_status: :completed)
      end

      @course
    end

    private

    def validate_draft!
      raise ValidationError, 'Generate a syllabus draft before publishing.' if @course.course_modules.empty?

      @course.course_modules.each do |course_module|
        raise ValidationError, "Module '#{course_module.title}' needs at least one lesson before publishing." if course_module.lessons.empty?

        course_module.lessons.each do |lesson|
          raise ValidationError, "Lesson '#{lesson.title}' needs at least one exam question before publishing." if lesson.questions.empty?
        end
      end
    end

    def normalize_positions!
      @course.course_modules.order(:position, :id).each.with_index(1) do |course_module, module_index|
        course_module.update!(position: module_index)

        course_module.lessons.order(:position, :id).each.with_index(1) do |lesson, lesson_index|
          lesson.update!(position: lesson_index, is_preview: lesson_index == 1)

          lesson.questions.order(:position, :id).each.with_index(1) do |question, question_index|
            question.update!(position: question_index)
          end
        end
      end
    end
  end
end