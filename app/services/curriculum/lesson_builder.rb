module Curriculum
  class LessonBuilder
    def initialize(course_module:, params:)
      @course_module = course_module
      @params = params.to_h.symbolize_keys
    end

    def call
      @course_module.lessons.create!(normalized_params)
    end

    private

    def normalized_params
      @params.merge(position: resolved_position)
    end

    def resolved_position
      return @params[:position] if @params[:position].present?

      @course_module.lessons.maximum(:position).to_i + 1
    end
  end
end