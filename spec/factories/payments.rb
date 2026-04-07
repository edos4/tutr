FactoryBot.define do
  factory :payment do
    association :user
    subscription { nil }
    amount_cents { 2_900 }
    currency { 'usd' }
    status { :succeeded }
    provider { 'stripe' }
    sequence(:provider_payment_id) { |index| "pay_#{index}" }
    paid_at { Time.current }
  end
end