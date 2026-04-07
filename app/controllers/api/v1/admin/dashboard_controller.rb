module Api
  module V1
    module Admin
      class DashboardController < BaseController
        before_action :authorize_admin_level!

        def show
          render json: {
            platform: ::Admin::PlatformAnalytics.new.call,
            courses: Course.published.order(:id).map { |course| ::Admin::CourseAnalytics.new(course: course).summary }
          }
        end
      end
    end
  end
end