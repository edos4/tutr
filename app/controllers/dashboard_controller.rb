class DashboardController < ActionController::Base
  include HtmlTokenAuthentication
  layout 'application'

  protect_from_forgery with: :null_session

  def show
    authenticate_user!
    @dashboard = Dashboard::StudentDashboardBuilder.new(user: current_user).call
    render :show
  end

  def update_theme
    theme = params.require(:theme)
    unless User.theme_preferences.key?(theme)
      return render plain: 'Invalid theme', status: :unprocessable_content
    end

    if current_user.present?
      current_user.update!(theme_preference: theme)
    else
      cookies[:dashboard_theme] = {
        value: theme,
        expires: 1.year.from_now,
        httponly: false
      }
    end

    if request.format.html? && params[:return_to].present?
      redirect_to(params[:return_to])
    else
      head :ok
    end
  end

  private
end