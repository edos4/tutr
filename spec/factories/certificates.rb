FactoryBot.define do
  factory :certificate do
    association :user
    association :course, :published
    provider { 'mock_certifier' }
    status { :pending }
    issued_at { nil }
    verification_url { nil }
    provider_certificate_id { nil }
    metadata { {} }

    trait :issued do
      status { :issued }
      issued_at { Time.current }
      verification_url { 'https://certificates.example.test/verify/cert_123' }
      provider_certificate_id { 'cert_123' }
    end
  end
end