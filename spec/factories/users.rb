FactoryBot.define do
  factory :user do
    sequence(:email) { |index| "user#{index}@example.com" }
    password { "Password123!" }
    password_confirmation { password }
    role { :student }
    plan { :free }
    theme_preference { :system }
    ai_credits_used { 0 }

    trait :student do
      role { :student }
    end

    trait :teacher do
      role { :teacher }
      plan { :pro }
    end

    trait :managed_teacher do
      role { :teacher }
      plan { :pro }
      association :managed_by, factory: [:user, :admin]
    end

    trait :admin do
      role { :admin }
      plan { :pro }
    end

    trait :super_admin do
      role { :super_admin }
      plan { :enterprise }
    end
  end
end
