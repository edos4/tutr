module Admin
  class BaseController < ActionController::Base
    include HtmlTokenAuthentication
    layout 'application'

    before_action :authenticate_user!
    before_action :authorize_admin_level!

    private

    def authorize_admin_level!
      return if current_user.admin_level?

      render plain: 'Forbidden', status: :forbidden
    end

    def api_bearer_token
      current_auth_token
    end
  end
end