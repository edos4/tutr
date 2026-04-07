module Billing
  class ProviderClient
    class BillingError < StandardError; end

    def self.build(setting:)
      case setting.provider
      when 'stripe'
        Billing::StripeClient.new(setting: setting)
      when 'paymongo'
        Billing::PaymongoClient.new(setting: setting)
      else
        raise BillingError, "Unsupported payment provider: #{setting.provider}"
      end
    end
  end
end