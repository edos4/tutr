module HtmlTokenAuthentication
  extend ActiveSupport::Concern

  included do
    include ApplicationHelper
    helper_method :current_user
    before_action :resolve_theme
  end

  private

  def current_user
    return @current_user if defined?(@current_user)

    token = current_auth_token
    @current_user = authenticate_with_token(token)
  end

  def authenticate_user!
    return if current_user.present?

    render plain: 'Unauthorized', status: :unauthorized
  end

  def current_auth_token
    bearer_token.presence || cookies.encrypted[:auth_token]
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