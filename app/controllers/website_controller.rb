class WebsiteController < ActionController::Base
  include HtmlTokenAuthentication

  layout 'application'

  def show
    @published_courses = Course.published.order(:id).limit(6)
    render :show
  end

  private

  def current_dashboard_path
    return '/admin/dashboard' if current_user&.admin_level?

    '/dashboard'
  end
  helper_method :current_dashboard_path
end