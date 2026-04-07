module Billing
  class CoursePurchaser
    def initialize(user:, course:, tenant_key:, resolver: Billing::GatewayResolver, client_factory: Billing::ProviderClient)
      @user = user
      @course = course
      @tenant_key = tenant_key
      @resolver = resolver
      @client_factory = client_factory
    end

    def call(amount_cents:, currency: 'usd', payment_method_token: nil)
      raise Billing::ProviderClient::BillingError, 'Course has already been purchased' if CoursePurchase.exists?(user: @user, course: @course)

      setting = @resolver.new(tenant_key: @tenant_key).call
      response = @client_factory.build(setting: setting).create_course_purchase(
        user: @user,
        course: @course,
        amount_cents: amount_cents,
        currency: currency,
        payment_method_token: payment_method_token,
        metadata: { tenant_key: @tenant_key }
      )

      CoursePurchase.transaction do
        purchase = CoursePurchase.create!(
          user: @user,
          course: @course,
          amount_cents: response.fetch(:amount_cents),
          provider: setting.provider,
          provider_payment_id: response.fetch(:provider_payment_id),
          purchased_at: response[:paid_at] || Time.current
        )
        Enrollment.find_by(user: @user, course: @course)&.update!(paid: true)
        purchase
      end
    end
  end
end