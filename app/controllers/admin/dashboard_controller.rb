module Admin
  class DashboardController < BaseController
    def show
      @platform = ::Admin::PlatformAnalytics.new.call
      @courses = Course.published.order(:id).map { |course| ::Admin::CourseAnalytics.new(course: course).summary }
      render :show
    end
  end
end