FactoryBot.define do
  factory :course do
    association :creator, factory: [:user, :managed_teacher]
    title { Faker::Educator.course_name }
    description { Faker::Lorem.paragraph(sentence_count: 2) }
    course_content { Faker::Lorem.paragraphs(number: 3).join("\n") }
    outcome { Faker::Lorem.sentence(word_count: 8) }
    target_goal { Course.target_goals.keys.sample }
    difficulty { Course.difficulties.keys.sample }
    duration_days { rand(14..60) }
    published { false }
    generation_status { :pending }

    trait :published do
      published { true }
    end
  end
end