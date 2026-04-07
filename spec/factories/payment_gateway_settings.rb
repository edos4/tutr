FactoryBot.define do
  factory :payment_gateway_setting do
    association :updated_by, factory: [:user, :super_admin]
    tenant_key { 'default' }
    provider { :stripe }
    active { false }
    environment { :test }
    public_key { 'pk_test_123' }
    secret_key { 'sk_test_123' }
    webhook_secret { 'whsec_test_123' }
    metadata { {} }

    trait :active do
      active { true }
    end

    trait :paymongo do
      provider { :paymongo }
      public_key { 'pk_test_paymongo' }
      secret_key { 'sk_test_paymongo' }
      webhook_secret { 'whsk_test_paymongo' }
    end
  end
end