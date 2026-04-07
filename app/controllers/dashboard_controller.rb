class DashboardController < ActionController::Base
  include ApplicationHelper
  layout 'application'

  protect_from_forgery with: :null_session
  helper_method :current_user

  before_action :resolve_theme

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

    head :ok
  end

  private

  def current_user
    return @current_user if defined?(@current_user)

    token = bearer_token
    @current_user = authenticate_with_token(token)
  end

  def authenticate_user!
    return if current_user.present?

    render plain: 'Unauthorized', status: :unauthorized
  end

  def bearer_token
    authorization = request.authorization
    return nil if authorization.blank?

    scheme, token = authorization.split(' ', 2)
    return nil unless scheme&.casecmp('Bearer')&.zero?

    token
  end

  def authenticate_with_token(token)
    return nil if token.blank?

    payload = Warden::JWTAuth::TokenDecoder.new.call(token)
    user = User.find_by(id: payload['sub'])
    return nil if user.nil? || user.jti != payload['jti']

    user
  rescue JWT::DecodeError, JWT::VerificationError, JWT::ExpiredSignature
    nil
  end

  def resolve_theme
    @resolved_theme = if current_user&.theme_preference.present? && current_user.theme_preference != 'system'
                        current_user.theme_preference
                      else
                        cookies[:dashboard_theme].presence || 'light'
                      end
  end
end