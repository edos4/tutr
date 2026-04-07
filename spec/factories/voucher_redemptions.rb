FactoryBot.define do
  factory :voucher_redemption do
    association :voucher
    association :user
    association :enrollment
    redeemed_at { Time.current }
  end
end