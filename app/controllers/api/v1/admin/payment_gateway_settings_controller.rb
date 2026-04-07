module Api
  module V1
    module Admin
      class PaymentGatewaySettingsController < BaseController
        before_action :authorize_super_admin!

        def index
          render json: { payment_gateway_settings: ::Admin::PaymentGatewaySettingsManager.new(actor: current_user).list(tenant_key: params[:tenant_key]) }
        end

        def create
          setting = ::Admin::PaymentGatewaySettingsManager.new(actor: current_user).create!(params: gateway_params.to_h.symbolize_keys)
          render json: { payment_gateway_setting: payment_gateway_payload(setting) }, status: :created
        end

        def activate
          setting = ::Admin::PaymentGatewaySettingsManager.new(actor: current_user).activate!(setting_id: params[:id])
          render json: { payment_gateway_setting: payment_gateway_payload(setting) }, status: :ok
        end

        private

        def gateway_params
          params.permit(:tenant_key, :provider, :environment, :active, :public_key, :secret_key, :webhook_secret, metadata: {})
        end

        def payment_gateway_payload(setting)
          {
            id: setting.id,
            tenant_key: setting.tenant_key,
            provider: setting.provider,
            environment: setting.environment,
            active: setting.active,
            public_key: setting.public_key,
            metadata: setting.metadata
          }
        end
      end
    end
  end
end