module Billing
  class WebhookProcessor
    def initialize(provider:, payload:, tenant_key: 'default')
      @provider = provider.to_s
      @payload = payload.is_a?(Hash) ? payload : payload.to_h
      @tenant_key = tenant_key
    end

    def call
      case @provider
      when 'stripe'
        process_stripe_event
      when 'paymongo'
        process_paymongo_event
      end
    end

    private

    def process_stripe_event
      event_type = @payload['type']
      object = @payload.dig('data', 'object') || @payload.dig('data', 'object'.to_sym) || @payload.dig('data', 'object')

      case event_type
      when 'invoice.paid'
        sync_subscription_payment!(object, :succeeded, status: :active)
      when 'invoice.payment_failed'
        sync_subscription_payment!(object, :failed, status: :past_due)
      when 'customer.subscription.updated'
        sync_subscription_record!(object)
      when 'customer.subscription.deleted'
        cancel_subscription_record!(object)
      when 'payment_intent.succeeded'
        sync_course_purchase_from_metadata!(object)
      end
    end

    def process_paymongo_event
      event_type = @payload.dig('data', 'attributes', 'type')
      data = @payload.dig('data', 'attributes', 'data') || {}
      attributes = data['attributes'] || {}

      case event_type
      when 'subscription.invoice.paid'
        sync_paymongo_subscription!(data, attributes, :succeeded, status: :active)
      when 'subscription.invoice.payment_failed', 'subscription.unpaid', 'subscription.past_due'
        sync_paymongo_subscription!(data, attributes, :failed, status: :past_due)
      when 'subscription.updated'
        sync_subscription_record_from_paymongo!(data, attributes)
      when 'payment.paid', 'checkout_session.payment.paid', 'link.payment.paid'
        sync_course_purchase_from_metadata!(attributes.merge('id' => data['id']))
      end
    end

    def sync_subscription_payment!(object, payment_status, status:)
      subscription = Subscription.find_by(provider_subscription_id: object['subscription'])
      return if subscription.nil?

      payment_id = object['payment_intent'] || object['id']
      Payment.find_or_create_by!(provider_payment_id: payment_id) do |payment|
        payment.user = subscription.user
        payment.subscription = subscription
        payment.amount_cents = object['amount_paid'] || 0
        payment.currency = object['currency'] || 'usd'
        payment.status = payment_status
        payment.provider = subscription.provider
        payment.paid_at = Time.current
      end

      subscription.update!(status: status)
      Billing::PlanEnforcer.sync_user_plan!(subscription.user)
      Ai::TutorRateLimiter.clear_cache!(user: subscription.user)
    end

    def sync_subscription_record!(object)
      subscription = Subscription.find_by(provider_subscription_id: object['id'])
      return if subscription.nil?

      subscription.update!(
        status: stripe_status_for(object['status']),
        current_period_start: time_from_unix(object['current_period_start']) || subscription.current_period_start,
        current_period_end: time_from_unix(object['current_period_end']) || subscription.current_period_end,
        canceled_at: time_from_unix(object['canceled_at']),
        plan: plan_from_metadata(object['metadata']) || subscription.plan
      )
      Billing::PlanEnforcer.sync_user_plan!(subscription.user)
      Ai::TutorRateLimiter.clear_cache!(user: subscription.user)
    end

    def cancel_subscription_record!(object)
      subscription = Subscription.find_by(provider_subscription_id: object['id'])
      return if subscription.nil?

      subscription.update!(status: :canceled, canceled_at: Time.current)
      Billing::PlanEnforcer.sync_user_plan!(subscription.user)
      Ai::TutorRateLimiter.clear_cache!(user: subscription.user)
    end

    def sync_paymongo_subscription!(data, attributes, payment_status, status:)
      subscription = Subscription.find_by(provider_subscription_id: data['id'] || attributes['subscription_id'])
      return if subscription.nil?

      payment_id = attributes['payment_id'] || data['id'] || @payload.dig('data', 'id')
      Payment.find_or_create_by!(provider_payment_id: payment_id) do |payment|
        payment.user = subscription.user
        payment.subscription = subscription
        payment.amount_cents = attributes['amount'] || 0
        payment.currency = (attributes['currency'] || 'php').downcase
        payment.status = payment_status
        payment.provider = subscription.provider
        payment.paid_at = Time.current
      end

      subscription.update!(status: status)
      Billing::PlanEnforcer.sync_user_plan!(subscription.user)
      Ai::TutorRateLimiter.clear_cache!(user: subscription.user)
    end

    def sync_subscription_record_from_paymongo!(data, attributes)
      subscription = Subscription.find_by(provider_subscription_id: data['id'])
      return if subscription.nil?

      subscription.update!(
        status: paymongo_status_for(attributes['status']),
        current_period_start: time_from_unix(attributes['current_period_start']) || subscription.current_period_start,
        current_period_end: time_from_unix(attributes['current_period_end']) || subscription.current_period_end,
        canceled_at: time_from_unix(attributes['canceled_at'])
      )
      Billing::PlanEnforcer.sync_user_plan!(subscription.user)
      Ai::TutorRateLimiter.clear_cache!(user: subscription.user)
    end

    def sync_course_purchase_from_metadata!(object)
      metadata = object['metadata'] || {}
      user = User.find_by(id: metadata['user_id'])
      course = Course.find_by(id: metadata['course_id'])
      return if user.nil? || course.nil?

      CoursePurchase.find_or_create_by!(provider_payment_id: object['id']) do |purchase|
        purchase.user = user
        purchase.course = course
        purchase.amount_cents = object['amount'] || object['amount_received'] || 0
        purchase.provider = @provider
        purchase.purchased_at = Time.current
      end
      Enrollment.find_by(user: user, course: course)&.update!(paid: true)
    end

    def plan_from_metadata(metadata)
      plan = metadata&.dig('plan')
      return nil if plan.blank?

      plan.to_s
    end

    def stripe_status_for(status)
      case status.to_s
      when 'active' then :active
      when 'past_due', 'unpaid' then :past_due
      when 'trialing' then :trialing
      else :canceled
      end
    end

    def paymongo_status_for(status)
      case status.to_s
      when 'active' then :active
      when 'past_due', 'unpaid' then :past_due
      when 'trialing' then :trialing
      else :canceled
      end
    end

    def time_from_unix(value)
      return nil if value.blank?

      Time.at(value).utc
    end
  end
end