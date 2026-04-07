FactoryBot.define do
  factory :question do
    association :lesson
    body { Faker::Lorem.sentence(word_count: 8) }
    question_type { :mcq }
    topic { 'Ruby Basics' }
    sequence(:position)
    explanation { Faker::Lorem.sentence(word_count: 10) }

    trait :code_output do
      question_type { :code_output }
      topic { 'Ruby Output' }
    end

    trait :without_choices do
      after(:build) do |question|
        question.choices.target.clear
      end
    end

    after(:build) do |question|
      next unless question.mcq?
      next if question.choices.any?

      question.choices.build(body: 'Correct option', is_correct: true)
      question.choices.build(body: 'Incorrect option', is_correct: false)
    end
  end
end