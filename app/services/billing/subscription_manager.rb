module Billing
  class SubscriptionManager
    def initialize(user:, tenant_key:, resolver: Billing::GatewayResolver, client_factory: Billing::ProviderClient)
      @user = user
      @tenant_key = tenant_key
      @resolver = resolver
      @client_factory = client_factory
    end

    def create!(plan:, payment_method_token: nil)
      setting = resolve_setting
      response = client_for(setting).create_subscription(
        user: @user,
        plan: plan,
        payment_method_token: payment_method_token,
        metadata: { tenant_key: @tenant_key }
      )

      Subscription.transaction do
        subscription = @user.subscriptions.create!(
          plan: plan,
          status: response.fetch(:status),
          provider: setting.provider,
          provider_subscription_id: response.fetch(:provider_subscription_id),
          current_period_start: response[:current_period_start],
          current_period_end: response[:current_period_end],
          canceled_at: response[:canceled_at]
        )
        Billing::PlanEnforcer.sync_user_plan!(@user)
        Ai::TutorRateLimiter.clear_cache!(user: @user)
        subscription
      end
    end

    def update!(subscription:, plan:, payment_method_token: nil)
      setting = resolve_setting(provider: subscription.provider)
      response = client_for(setting).update_subscription(
        subscription: subscription,
        plan: plan,
        payment_method_token: payment_method_token,
        metadata: { tenant_key: @tenant_key }
      )

      subscription.update!(
        plan: plan,
        status: response.fetch(:status),
        current_period_start: response[:current_period_start],
        current_period_end: response[:current_period_end],
        canceled_at: response[:canceled_at]
      )
      Billing::PlanEnforcer.sync_user_plan!(@user)
      Ai::TutorRateLimiter.clear_cache!(user: @user)
      subscription
    end

    def cancel!(subscription:)
      setting = resolve_setting(provider: subscription.provider)
      response = client_for(setting).cancel_subscription(subscription: subscription)

      subscription.update!(
        status: response.fetch(:status),
        current_period_start: response[:current_period_start] || subscription.current_period_start,
        current_period_end: response[:current_period_end] || subscription.current_period_end,
        canceled_at: response[:canceled_at] || Time.current
      )
      Billing::PlanEnforcer.sync_user_plan!(@user)
      Ai::TutorRateLimiter.clear_cache!(user: @user)
      subscription
    end

    private

    def resolve_setting(provider: nil)
      @resolver.new(tenant_key: @tenant_key).call(provider: provider)
    end

    def client_for(setting)
      @client_factory.build(setting: setting)
    end
  end
end