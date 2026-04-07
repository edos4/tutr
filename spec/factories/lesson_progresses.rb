FactoryBot.define do
  factory :lesson_progress do
    association :user
    association :lesson
    status { :not_started }
    due_at { Time.current + lesson.due_offset_days.days }
    started_at { nil }
    completed_at { nil }

    trait :completed do
      status { :completed }
      started_at { 2.days.ago }
      completed_at { 1.day.ago }
    end

    trait :overdue do
      status { :in_progress }
      started_at { 3.days.ago }
      due_at { 1.day.ago }
    end
  end
end