module Admin
  class UsersController < BaseController
    helper_method :api_bearer_token

    def index
      @role_scope = current_user.super_admin? ? 'admin' : 'teacher'
      @managed_users = ::Admin::UserProvisioner.new(actor: current_user).list(role: @role_scope)
      render :index
    end
  end
end