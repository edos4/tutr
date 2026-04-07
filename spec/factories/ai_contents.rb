FactoryBot.define do
  factory :ai_content do
    sequence(:cache_key) { |index| "curriculum:course:#{index}:v1" }
    content_type { :curriculum }
    body do
      {
        modules: [
          {
            title: 'Generated Module',
            description: 'Generated description',
            position: 1,
            lessons: [
              {
                title: 'Generated Lesson',
                body: 'Generated body',
                position: 1,
                due_offset_days: 1
              }
            ]
          }
        ]
      }.to_json
    end
    generated_at { Time.current }
    model_used { 'gpt-4o' }
    tokens_used { 321 }
    metadata { {} }
  end
end