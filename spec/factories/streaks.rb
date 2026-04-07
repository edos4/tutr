FactoryBot.define do
  factory :streak do
    association :user
    current_streak { 0 }
    longest_streak { 0 }
    last_activity_date { nil }
  end
end