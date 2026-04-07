FactoryBot.define do
  factory :coding_question do
    association :lesson
    prompt { "puts 2 + 2" }
    expected_output { '4' }
    validation_type { :exact_match }
    language { 'ruby' }
  end
end