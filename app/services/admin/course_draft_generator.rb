module Admin
  class CourseDraftGenerator
    class NotAuthorizedError < StandardError; end

    def initialize(course:, actor:, curriculum_generator: Ai::CurriculumGenerator, mark_failed_on_error: true)
      @course = course
      @actor = actor
      @curriculum_generator = curriculum_generator
      @mark_failed_on_error = mark_failed_on_error
    end

    def call
      raise NotAuthorizedError, 'You are not authorized to generate a draft for this course' unless @actor&.can_manage_course?(@course)

      @course.update!(published: false, generation_status: :generating)
      result = @curriculum_generator.new(course: @course, version: next_version).call
      @course.update!(generation_status: :completed)
      result
    rescue StandardError
      @course.update!(generation_status: :failed) if @mark_failed_on_error
      raise
    end

    private

    def next_version
      AiContent.where(content_type: :curriculum)
               .where('cache_key LIKE ?', "curriculum:course:#{@course.id}:v%")
               .count + 1
    end
  end
end