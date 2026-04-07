RSpec.describe 'Full learning flow', type: :request do
  let(:teacher) { create(:user, :teacher) }
  let(:student) { create(:user, :student, plan: :pro) }
  let(:course) { create(:course, :published, creator: teacher) }
  let(:course_module) { create(:course_module, course: course, position: 1) }
  let(:lesson) { create(:lesson, course_module: course_module, position: 1, title: 'Routing Deep Dive', body: 'Routes decide which controller action handles the request.') }
  let(:question) do
    build(:question, :without_choices, lesson: lesson, topic: 'Routing Basics', explanation: 'Trace the route helper and compare the path segments.')
  end

  before do
    question.choices.build(body: 'resources :projects', is_correct: true)
    question.choices.build(body: 'project route typo', is_correct: false)
    question.save!

    create(:ai_model_setting, :active, provider: :openai, environment: :test, model_name: 'gpt-4o-mini', base_url: 'https://api.openai.com')

    stub_request(:post, 'https://api.openai.com/v1/chat/completions')
      .to_return(
        {
          status: 200,
          body: {
            choices: [{ message: { content: { explanation: 'Use the route helper that matches the HTTP verb.', worked_examples: ['example one'], practice_questions: ['question one'] }.to_json } }],
            usage: { total_tokens: 41 }
          }.to_json,
          headers: { 'Content-Type' => 'application/json' }
        },
        {
          status: 200,
          body: {
            choices: [{ message: { content: 'Start by comparing the named helper to the actual route definition.' } }],
            usage: { total_tokens: 23 }
          }.to_json,
          headers: { 'Content-Type' => 'application/json' }
        }
      )
  end

  it 'tracks the full progression from enrollment to dashboard reflection' do
    post "/api/v1/courses/#{course.id}/enroll", params: { goal: 'get_job' }.to_json, headers: auth_headers_for(student)
    expect(response).to have_http_status(:created)

    wrong_choice = question.choices.find_by!(body: 'project route typo')
    3.times do
      perform_enqueued_jobs do
        post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions/#{question.id}/answer",
             params: { choice_id: wrong_choice.id }.to_json,
             headers: auth_headers_for(student)
      end
      expect(response).to have_http_status(:ok)
    end

    weakness = StudentWeakness.find_by!(user: student, topic: 'Routing Basics')
    expect(weakness.error_count).to eq(3)

    encoded_topic = ERB::Util.url_encode('Routing Basics')
    get "/api/v1/weaknesses/#{encoded_topic}/remediation", headers: auth_headers_for(student)
    expect(response).to have_http_status(:ok)

    correct_choice = question.choices.find_by!(body: 'resources :projects')
    post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions/#{question.id}/answer",
         params: { choice_id: correct_choice.id }.to_json,
         headers: auth_headers_for(student)
    expect(response).to have_http_status(:ok)

    perform_enqueued_jobs do
      post '/api/v1/tutor/ask', params: { lesson_id: lesson.id, prompt: 'How do I reason about RESTful routes?' }.to_json, headers: auth_headers_for(student)
    end
    expect(response).to have_http_status(:accepted)

    log_id = JSON.parse(response.body).fetch('log_id')
    get "/api/v1/tutor/logs/#{log_id}", headers: auth_headers_for(student)
    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body)).to include('status' => 'completed')

    get '/api/v1/dashboard', headers: auth_headers_for(student)
    expect(response).to have_http_status(:ok)

    body = JSON.parse(response.body)
    expect(body.fetch('enrollments').first.fetch('progress_percentage')).to eq(100)
    expect(body.fetch('weaknesses')).to include(include('topic' => 'Routing Basics', 'remediation_available' => true))
    expect(body.fetch('recent_activity')).not_to be_empty
  end
end