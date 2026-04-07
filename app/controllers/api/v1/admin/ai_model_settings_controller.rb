module Api
  module V1
    module Admin
      class AiModelSettingsController < BaseController
        before_action :authorize_super_admin!

        def index
          render json: { ai_model_settings: ::Admin::AiModelSettingsManager.new(actor: current_user).list }
        end

        def activate
          setting = ::Admin::AiModelSettingsManager.new(actor: current_user).activate!(setting_id: params[:id])
          render json: {
            ai_model_setting: {
              id: setting.id,
              provider: setting.provider,
              model_name: setting.model_name,
              environment: setting.environment,
              active: setting.active
            }
          }, status: :ok
        end
      end
    end
  end
end