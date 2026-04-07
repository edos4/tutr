module Admin
  class PaymentGatewaySettingsManager
    class NotAuthorizedError < StandardError; end

    def initialize(actor:)
      @actor = actor
    end

    def list(tenant_key: nil)
      authorize!

      scope = PaymentGatewaySetting.order(:tenant_key, :environment, { active: :desc }, :provider, :id)
      scope = scope.where(tenant_key: tenant_key) if tenant_key.present?
      scope.map do |setting|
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

    def create!(params:)
      authorize!

      PaymentGatewaySetting.create!(params.merge(updated_by: @actor))
    end

    def activate!(setting_id:)
      authorize!

      setting = PaymentGatewaySetting.find(setting_id)
      PaymentGatewaySetting.transaction do
        PaymentGatewaySetting.where(tenant_key: setting.tenant_key, environment: setting.environment).update_all(active: false)
        setting.update!(active: true, updated_by: @actor)
      end
      setting
    end

    private

    def authorize!
      raise NotAuthorizedError, 'Only super admins can manage payment gateway settings' unless @actor&.super_admin?
    end
  end
end