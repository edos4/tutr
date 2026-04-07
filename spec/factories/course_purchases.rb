FactoryBot.define do
  factory :course_purchase do
    association :user
    association :course, :published
    amount_cents { 9_900 }
    provider { 'stripe' }
    sequence(:provider_payment_id) { |index| "purchase_#{index}" }
    purchased_at { Time.current }
  end
end