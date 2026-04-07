FactoryBot.define do
  factory :ai_tutor_log do
    association :user
    association :lesson
    prompt { 'How should I approach this lesson?' }
    response { nil }
    tokens_used { nil }
    status { :pending }
    completed_at { nil }

    trait :completed do
      response { 'Start from the data flow and reason about one branch at a time.' }
      tokens_used { 48 }
      status { :completed }
      completed_at { Time.current }
    end
  end
end