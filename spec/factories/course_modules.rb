FactoryBot.define do
  factory :course_module do
    association :course
    sequence(:title) { |index| "Module #{index}" }
    description { Faker::Lorem.paragraph(sentence_count: 2) }
    sequence(:position)
  end
end