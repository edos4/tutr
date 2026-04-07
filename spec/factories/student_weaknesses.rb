FactoryBot.define do
  factory :student_weakness do
    association :user
    topic { 'Active Record Associations' }
    error_count { 1 }
    last_triggered_at { Time.current }

    trait :critical do
      error_count { 3 }
    end
  end
end