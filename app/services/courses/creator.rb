module Courses
  class Creator
    class NotAuthorizedError < StandardError; end

    def initialize(params:, creator:)
      @params = params
      @creator = creator
    end

    def call
      raise NotAuthorizedError, 'You are not authorized to create courses' unless @creator&.can_create_courses?

      Course.create!(@params.merge(created_by_id: @creator.id))
    end
  end
end