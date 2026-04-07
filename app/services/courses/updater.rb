module Courses
  class Updater
    class NotAuthorizedError < StandardError; end

    def initialize(course:, params:, actor:)
      @course = course
      @params = params
      @actor = actor
    end

    def call
      raise NotAuthorizedError, 'You are not authorized to update this course' unless @actor&.can_manage_course?(@course)

      @course.update!(@params)
      @course
    end
  end
end