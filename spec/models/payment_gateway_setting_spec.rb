RSpec.describe PaymentGatewaySetting, type: :model do
  subject(:payment_gateway_setting) { build(:payment_gateway_setting) }

  it { is_expected.to belong_to(:updated_by).class_name('User') }
  it { is_expected.to validate_presence_of(:tenant_key) }
  it { is_expected.to define_enum_for(:provider).with_values(stripe: 0, paymongo: 1).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:environment).with_values(development: 0, test: 1, staging: 2, production: 3).backed_by_column_of_type(:integer) }

  it 'allows only one active gateway per tenant and environment' do
    create(:payment_gateway_setting, :active, tenant_key: 'acme', environment: :test)
    duplicate = build(:payment_gateway_setting, :active, tenant_key: 'acme', environment: :test, provider: :paymongo)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:active]).to include('allows only one active payment gateway per tenant and environment')
  end
end