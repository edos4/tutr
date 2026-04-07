module Admin
  class BaseController < ActionController::Base
    layout 'application'
    helper_method :current_user, :api_bearer_token

    before_action :authenticate_user!
    before_action :authorize_admin_level!
    before_action :resolve_theme

    private

    def current_user
      return @current_user if defined?(@current_user)

      token = bearer_token
      return @current_user = nil if token.blank?

      payload = Warden::JWTAuth::TokenDecoder.new.call(token)
      user = User.find_by(id: payload['sub'])
      @current_user = user if user.present? && user.jti == payload['jti']
    rescue JWT::DecodeError, JWT::VerificationError, JWT::ExpiredSignature
      @current_user = nil
    end

    def authenticate_user!
      return if current_user.present?

      render plain: 'Unauthorized', status: :unauthorized
    end

    def authorize_admin_level!
      return if current_user.admin_level?

      render plain: 'Forbidden', status: :forbidden
    end

    def resolve_theme
      @resolved_theme = if current_user&.theme_preference.present? && current_user.theme_preference != 'system'
                          current_user.theme_preference
                        else
                          cookies[:dashboard_theme].presence || 'light'
                        end
    end

    def api_bearer_token
      bearer_token
    end

    def bearer_token
      authorization = request.authorization
      return nil if authorization.blank?

      scheme, token = authorization.split(' ', 2)
      return nil unless scheme&.casecmp('Bearer')&.zero?

      token
    end
  end
end