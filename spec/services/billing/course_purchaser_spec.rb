RSpec.describe Billing::CoursePurchaser, type: :service do
  let(:user) { create(:user, :student) }
  let(:course) { create(:course, :published) }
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

  it 'creates a course purchase and marks the enrollment as paid when present' do
    enrollment = create(:enrollment, user: user, course: course, paid: false)
    allow(client).to receive(:create_course_purchase).and_return(
      provider_payment_id: 'pi_123',
      status: 'succeeded',
      amount_cents: 12_500,
      currency: 'usd',
      paid_at: Time.current
    )

    purchase = described_class.new(user: user, course: course, tenant_key: 'default', resolver: resolver, client_factory: client_factory).call(amount_cents: 12_500, payment_method_token: 'pm_123')

    expect(purchase).to be_persisted
    expect(enrollment.reload.paid).to be(true)
  end

  it 'rejects duplicate purchases' do
    create(:course_purchase, user: user, course: course)

    expect do
      described_class.new(user: user, course: course, tenant_key: 'default', resolver: resolver, client_factory: client_factory).call(amount_cents: 12_500)
    end.to raise_error(Billing::ProviderClient::BillingError, 'Course has already been purchased')
  end
end