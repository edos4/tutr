FactoryBot.define do
  factory :subscription do
    association :user
    plan { :pro }
    status { :active }
    provider { 'stripe' }
    sequence(:provider_subscription_id) { |index| "sub_#{index}" }
    current_period_start { Time.current.beginning_of_day }
    current_period_end { 1.month.from_now }
    canceled_at { nil }

    trait :past_due do
      status { :past_due }
    end

    trait :canceled do
      status { :canceled }
      canceled_at { Time.current }
    end
  end
end