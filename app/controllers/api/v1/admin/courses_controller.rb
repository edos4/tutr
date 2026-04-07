module Api
  module V1
    module Admin
      class CoursesController < BaseController
        before_action :set_course
        before_action :authorize_course_analytics!

        def show
          render json: ::Admin::CourseAnalytics.new(course: @course).call
        end

        private

        def set_course
          @course = Course.find(params[:id])
        end

        def authorize_course_analytics!
          return if current_user.can_view_course_analytics?(@course)

          render_forbidden('You are not authorized to view analytics for this course')
        end
      end
    end
  end
end