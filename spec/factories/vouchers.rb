FactoryBot.define do
  factory :voucher do
    association :course, :published
    association :created_by, factory: [:user, :admin]
    sequence(:code) { |index| "COURSE-#{index}" }
    active { true }
    max_redemptions { 10 }
    redemptions_count { 0 }
    expires_at { 2.weeks.from_now }
    metadata { {} }
  end
end