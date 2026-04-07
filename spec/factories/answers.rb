FactoryBot.define do
  factory :answer do
    association :user
    association :question
    choice { question.mcq? ? question.choices.find(&:is_correct?) || question.choices.first : nil }
    answer_text { question.code_output? ? question.coding_question&.expected_output.to_s : nil }
    is_correct { true }
    answered_at { Time.current }

    trait :correct do
      is_correct { true }
    end

    trait :incorrect do
      is_correct { false }
      choice { question.mcq? ? question.choices.reject(&:is_correct?).first || question.choices.first : nil }
      answer_text { question.code_output? ? 'wrong output' : nil }
    end
  end
end