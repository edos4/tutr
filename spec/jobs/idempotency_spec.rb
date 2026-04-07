RSpec.describe 'Job idempotency', type: :job do
  it 'does not duplicate curriculum content when rerunning GenerateCurriculumJob' do
    course = create(:course)
    create(:ai_model_setting, :active, provider: :openai, environment: :test, model_name: 'gpt-4o-mini', base_url: 'https://api.openai.com')

    stub_request(:post, 'https://api.openai.com/v1/chat/completions')
      .to_return(
        status: 200,
        body: {
          choices: [{ message: { content: { modules: [{ title: 'Module 1', description: 'Setup module', position: 1, lessons: [{ title: 'Lesson 1', body: 'Do the work.', position: 1, due_offset_days: 1, questions: [{ body: 'What comes first?', topic: 'Setup', explanation: 'Start with the base layer.', position: 1, choices: [{ body: 'Setup', is_correct: true }, { body: 'Deploy', is_correct: false }] }] }] }] }.to_json } }],
          usage: { total_tokens: 77 }
        }.to_json,
        headers: { 'Content-Type' => 'application/json' }
      )

    described_class = Ai::GenerateCurriculumJob
    described_class.perform_now(course.id)
    described_class.perform_now(course.id)

    expect(course.reload.course_modules.count).to eq(1)
    expect(course.lessons.count).to eq(1)
    expect(AiContent.where(cache_key: "curriculum:course:#{course.id}:v1").count).to eq(1)
  end

  it 'does not duplicate remediation content when rerunning RemediateWeaknessJob' do
    student = create(:user, :student)
    lesson = create(:lesson, body: 'Routes map requests to controller actions.')
    create(:question, lesson: lesson, topic: 'Routing Basics')
    create(:student_weakness, user: student, topic: 'Routing Basics', error_count: 3)
    create(:ai_model_setting, :active, provider: :openai, environment: :test, model_name: 'gpt-4o-mini', base_url: 'https://api.openai.com')

    stub_request(:post, 'https://api.openai.com/v1/chat/completions')
      .to_return(
        status: 200,
        body: {
          choices: [{ message: { content: { explanation: 'Use route helpers.', worked_examples: ['example'], practice_questions: ['question'] }.to_json } }],
          usage: { total_tokens: 66 }
        }.to_json,
        headers: { 'Content-Type' => 'application/json' }
      )

    job = Ai::RemediateWeaknessJob
    job.perform_now(student.id, 'Routing Basics')
    job.perform_now(student.id, 'Routing Basics')

    expect(AiContent.where(content_type: :remediation).count).to eq(1)
  end
end