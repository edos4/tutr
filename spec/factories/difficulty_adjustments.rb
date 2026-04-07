FactoryBot.define do
  factory :difficulty_adjustment do
    association :user
    association :lesson
    original_difficulty { 'intermediate' }
    adjusted_difficulty { 'advanced' }
    reason { 'Recent accuracy is above 90%' }
    adjusted_at { Time.current }
  end
end