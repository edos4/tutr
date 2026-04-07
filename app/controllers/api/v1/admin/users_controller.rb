module Api
  module V1
    module Admin
      class UsersController < BaseController
        before_action :authorize_admin_level!

        def index
          render json: { users: ::Admin::UserProvisioner.new(actor: current_user).list(role: params[:role]) }
        rescue ::Admin::UserProvisioner::NotAuthorizedError => error
          render_forbidden(error.message)
        end

        def create
          user = ::Admin::UserProvisioner.new(actor: current_user).create!(params: user_params.to_h.symbolize_keys)
          render json: {
            user: {
              id: user.id,
              email: user.email,
              role: user.role,
              plan: user.plan,
              managed_by_id: user.managed_by_id
            }
          }, status: :created
        rescue ::Admin::UserProvisioner::NotAuthorizedError => error
          render_forbidden(error.message)
        end

        private

        def user_params
          params.require(:user).permit(:email, :password, :password_confirmation, :theme_preference, :role)
        end
      end
    end
  end
end