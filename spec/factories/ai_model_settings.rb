FactoryBot.define do
  factory :ai_model_setting do
    association :updated_by, factory: [:user, :super_admin]
    provider { :openai }
    sequence(:model_name) { |index| "gpt-4o-#{index}" }
    base_url { 'https://api.openai.com' }
    active { false }
    environment { :test }

    trait :active do
      active { true }
    end

    trait :ollama do
      provider { :ollama }
      model_name { 'gemma4:e4b' }
      base_url { 'http://127.0.0.1:11434' }
    end
  end
end