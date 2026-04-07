FactoryBot.define do
  factory :enrollment do
    association :user
    association :course, :published
    goal { :build_saas }
    enrolled_at { Time.current }
    status { :active }
    paid { false }

    trait :paid do
      paid { true }
    end
  end
end