RSpec.describe 'API V1 Tutor', type: :request do
  let(:student) { create(:user, :student, plan: :free) }
  let(:lesson) { create(:lesson) }

  describe 'POST /api/v1/tutor/ask' do
    it 'creates a pending tutor log and enqueues the response job' do
      expect do
        post '/api/v1/tutor/ask', params: { lesson_id: lesson.id, prompt: 'How should I debug this?' }.to_json, headers: auth_headers_for(student)
      end.to change(AiTutorLog, :count).by(1)

      expect(response).to have_http_status(:accepted)
      expect(parsed_body).to include('status' => 'pending')
      expect(Ai::TutorResponseJob).to have_been_enqueued
    end

    it 'accepts a cookie-authenticated tutor request without an authorization header' do
      post '/login', params: {
        user: {
          email: student.email,
          password: 'Password123!'
        }
      }

      expect do
        post '/api/v1/tutor/ask',
             params: { lesson_id: lesson.id, prompt: 'What does this lesson mean?' }.to_json,
             headers: {
               'ACCEPT' => 'application/json',
               'CONTENT_TYPE' => 'application/json'
             }
      end.to change(AiTutorLog, :count).by(1)

      expect(response).to have_http_status(:accepted)
      expect(parsed_body).to include('status' => 'pending')
    end

    it 'returns 429 when the rate limit is exceeded' do
      create_list(:ai_tutor_log, 10, user: student, created_at: Time.current)

      post '/api/v1/tutor/ask', params: { lesson_id: lesson.id, prompt: 'How should I debug this?' }.to_json, headers: auth_headers_for(student)

      expect(response).to have_http_status(:too_many_requests)
      expect(parsed_body).to eq('error' => 'rate_limit_exceeded')
    end
  end

  describe 'GET /api/v1/tutor/logs/:id' do
    it 'returns the pending status before completion' do
      log = create(:ai_tutor_log, user: student, lesson: lesson, status: :pending)

      get "/api/v1/tutor/logs/#{log.id}", headers: auth_headers_for(student)

      expect(response).to have_http_status(:ok)
      expect(parsed_body).to include('status' => 'pending')
    end

    it 'returns the completed response after completion' do
      log = create(:ai_tutor_log, :completed, user: student, lesson: lesson, response: 'Try tracing the variables.')

      get "/api/v1/tutor/logs/#{log.id}", headers: auth_headers_for(student)

      expect(parsed_body).to include('status' => 'completed', 'response' => 'Try tracing the variables.')
    end
  end

  describe 'GET /api/v1/tutor/usage' do
    it 'returns the correct used limit and remaining values' do
      create_list(:ai_tutor_log, 4, user: student, created_at: Time.current)

      get '/api/v1/tutor/usage', headers: auth_headers_for(student)

      expect(response).to have_http_status(:ok)
      expect(parsed_body).to include('used' => 4, 'limit' => 10, 'remaining' => 6)
    end
  end

  describe 'GET /api/v1/tutor/history' do
    it 'returns only the current users tutor logs with pagination' do
      own_log = create(:ai_tutor_log, user: student, created_at: 1.hour.ago)
      create(:ai_tutor_log, user: create(:user, :student), created_at: Time.current)

      get '/api/v1/tutor/history', params: { page: 1, per_page: 10 }, headers: auth_headers_for(student)

      expect(response).to have_http_status(:ok)
      expect(parsed_body.fetch('logs').map { |log| log['id'] }).to contain_exactly(own_log.id)
    end
  end

  def parsed_body
    JSON.parse(response.body)
  end
end