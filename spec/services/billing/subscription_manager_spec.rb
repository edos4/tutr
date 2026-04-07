RSpec.describe Billing::SubscriptionManager, type: :service do
  let(:user) { create(:user, :student, plan: :free) }
  let(:resolver) { class_double(Billing::GatewayResolver) }
  let(:resolver_instance) { instance_double(Billing::GatewayResolver) }
  let(:client_factory) { class_double(Billing::ProviderClient) }
  let(:client) { instance_double(Billing::StripeClient) }
  let(:setting) { create(:payment_gateway_setting, :active, provider: :stripe, tenant_key: 'default') }

  before do
    allow(resolver).to receive(:new).with(tenant_key: 'default').and_return(resolver_instance)
    allow(resolver_instance).to receive(:call).and_return(setting)
    allow(client_factory).to receive(:build).with(setting: setting).and_return(client)
  end

  it 'creates a subscription and syncs the denormalized user plan' do
    allow(client).to receive(:create_subscription).and_return(
      provider_subscription_id: 'sub_stripe_123',
      status: 'active',
      current_period_start: Time.current,
      current_period_end: 1.month.from_now,
      canceled_at: nil
    )

    subscription = described_class.new(user: user, tenant_key: 'default', resolver: resolver, client_factory: client_factory).create!(plan: :pro, payment_method_token: 'pm_123')

    expect(subscription).to be_persisted
    expect(subscription.provider).to eq('stripe')
    expect(user.reload.plan).to eq('pro')
  end

  it 'updates a subscription plan' do
    subscription = create(:subscription, user: user, plan: :pro, provider: 'stripe')
    allow(client).to receive(:update_subscription).and_return(
      provider_subscription_id: subscription.provider_subscription_id,
      status: 'active',
      current_period_start: subscription.current_period_start,
      current_period_end: 1.month.from_now,
      canceled_at: nil
    )

    result = described_class.new(user: user, tenant_key: 'default', resolver: resolver, client_factory: client_factory).update!(subscription: subscription, plan: :enterprise)

    expect(result.reload.plan).to eq('enterprise')
  end

  it 'cancels a subscription' do
    subscription = create(:subscription, user: user, plan: :pro, provider: 'stripe')
    allow(client).to receive(:cancel_subscription).and_return(
      provider_subscription_id: subscription.provider_subscription_id,
      status: 'canceled',
      current_period_start: subscription.current_period_start,
      current_period_end: subscription.current_period_end,
      canceled_at: Time.current
    )

    result = described_class.new(user: user, tenant_key: 'default', resolver: resolver, client_factory: client_factory).cancel!(subscription: subscription)

    expect(result.reload.status).to eq('canceled')
    expect(user.reload.plan).to eq('free')
  end
end