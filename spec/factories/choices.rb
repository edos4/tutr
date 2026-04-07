FactoryBot.define do
  factory :choice do
    association :question
    body { Faker::Lorem.sentence(word_count: 4) }
    is_correct { false }

    trait :correct do
      is_correct { true }
    end
  end
end