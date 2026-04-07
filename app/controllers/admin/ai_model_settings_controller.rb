module Admin
  class AiModelSettingsController < BaseController
    before_action :authorize_super_admin!

    def index
      @settings = ::Admin::AiModelSettingsManager.new(actor: current_user).list
      render :index
    end

    private

    def authorize_super_admin!
      return if current_user.super_admin?

      render plain: 'Forbidden', status: :forbidden
    end
  end
end