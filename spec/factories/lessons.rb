FactoryBot.define do
  factory :lesson do
    association :course_module
    sequence(:title) { |index| "Lesson #{index}" }
    body { Faker::Lorem.paragraph(sentence_count: 3) }
    sequence(:position)
    is_preview { false }
    due_offset_days { position }

    trait :preview do
      is_preview { true }
    end
  end
end