module Billing
  class StripeClient
    def initialize(setting:)
      @setting = setting
      Stripe.api_key = @setting.secret_key if @setting.secret_key.present?
    end

    def create_subscription(user:, plan:, payment_method_token: nil, metadata: {})
      response = Stripe::Subscription.create(
        customer: stripe_customer_reference_for(user),
        items: [{ price: stripe_price_identifier_for(plan) }],
        default_payment_method: payment_method_token,
        metadata: metadata.merge('plan' => plan.to_s)
      )

      normalize_subscription(response)
    end

    def update_subscription(subscription:, plan:, payment_method_token: nil, metadata: {})
      response = Stripe::Subscription.update(
        subscription.provider_subscription_id,
        items: [{ price: stripe_price_identifier_for(plan) }],
        default_payment_method: payment_method_token,
        metadata: metadata.merge('plan' => plan.to_s)
      )

      normalize_subscription(response)
    end

    def cancel_subscription(subscription:)
      response = Stripe::Subscription.cancel(subscription.provider_subscription_id)

      normalize_subscription(response)
    end

    def create_course_purchase(user:, course:, amount_cents:, currency:, payment_method_token: nil, metadata: {})
      response = Stripe::PaymentIntent.create(
        amount: amount_cents,
        currency: currency,
        confirm: true,
        payment_method: payment_method_token,
        metadata: metadata.merge('course_id' => course.id, 'user_id' => user.id)
      )

      {
        provider_payment_id: response.id,
        status: response.status,
        amount_cents: response.amount,
        currency: response.currency,
        paid_at: Time.current
      }
    end

    private

    def normalize_subscription(response)
      {
        provider_subscription_id: response.id,
        status: normalize_subscription_status(response.status),
        current_period_start: time_from_unix(response.current_period_start),
        current_period_end: time_from_unix(response.current_period_end),
        canceled_at: time_from_unix(response.canceled_at)
      }
    end

    def normalize_subscription_status(status)
      case status.to_s
      when 'active'
        'active'
      when 'past_due', 'unpaid'
        'past_due'
      when 'trialing'
        'trialing'
      else
        'canceled'
      end
    end

    def time_from_unix(value)
      return nil if value.blank?

      Time.at(value).utc
    end

    def stripe_customer_reference_for(user)
      "cus_#{user.id}"
    end

    def stripe_price_identifier_for(plan)
      ENV.fetch("STRIPE_PRICE_#{plan.to_s.upcase}", "price_#{plan}")
    end
  end
end