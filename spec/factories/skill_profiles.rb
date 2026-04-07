FactoryBot.define do
  factory :skill_profile do
    association :user
    overall_level { :beginner }
    skill_data do
      {
        'ruby_basics' => {
          'score' => 48.0,
          'questions_answered' => 4,
          'last_updated' => Date.current.iso8601
        }
      }
    end
  end
end