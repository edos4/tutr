RSpec.describe Admin::PaymentGatewaySettingsManager, type: :service do
  describe '#list' do
    it 'lists tenant-scoped settings for super admins' do
      actor = create(:user, :super_admin)
      stripe = create(:payment_gateway_setting, :active, tenant_key: 'default')
      paymongo = create(:payment_gateway_setting, :paymongo, tenant_key: 'default')

      result = described_class.new(actor: actor).list(tenant_key: 'default')

      expect(result.map { |setting| setting[:id] }).to include(stripe.id, paymongo.id)
    end
  end

  describe '#create!' do
    it 'creates a payment gateway setting for a tenant' do
      actor = create(:user, :super_admin)

      setting = described_class.new(actor: actor).create!(params: {
        tenant_key: 'acme',
        provider: :paymongo,
        environment: :test,
        public_key: 'pk_test_paymongo',
        secret_key: 'sk_test_paymongo',
        webhook_secret: 'whsk_test_paymongo',
        active: false,
        metadata: { region: 'ph' }
      })

      expect(setting).to be_persisted
      expect(setting.tenant_key).to eq('acme')
      expect(setting.provider).to eq('paymongo')
    end
  end

  describe '#activate!' do
    it 'activates one provider per tenant and environment' do
      actor = create(:user, :super_admin)
      active_setting = create(:payment_gateway_setting, :active, tenant_key: 'acme', environment: :test)
      inactive_setting = create(:payment_gateway_setting, :paymongo, tenant_key: 'acme', environment: :test, active: false)

      described_class.new(actor: actor).activate!(setting_id: inactive_setting.id)

      expect(active_setting.reload.active).to be(false)
      expect(inactive_setting.reload.active).to be(true)
    end
  end
end