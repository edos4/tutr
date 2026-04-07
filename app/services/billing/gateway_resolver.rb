module Billing
  class GatewayResolver
    class MissingGatewayError < StandardError; end

    def initialize(tenant_key:, environment: Rails.env)
      @tenant_key = tenant_key.presence || 'default'
      @environment = environment.to_s
    end

    def call(provider: nil)
      scope = PaymentGatewaySetting.where(
        tenant_key: @tenant_key,
        environment: PaymentGatewaySetting.environments.fetch(@environment)
      )
      scope = scope.where(provider: provider) if provider.present?

      setting = provider.present? ? scope.first : scope.find_by(active: true)
      raise MissingGatewayError, "No payment gateway configured for tenant #{@tenant_key} in #{@environment}" if setting.nil?

      setting
    end
  end
end