RSpec.describe 'API V1 Auth', type: :request do
  describe 'POST /api/v1/auth/register' do
    let(:params) do
      {
        user: {
          email: 'new.user@example.com',
          password: 'Password123!',
          password_confirmation: 'Password123!'
        }
      }
    end

    it 'creates a user and returns a token' do
      expect do
        post '/api/v1/auth/register', params: params.to_json, headers: json_headers
      end.to change(User, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(parsed_body['token']).to be_present
      expect(parsed_body.dig('user', 'role')).to eq('student')
    end

    it 'returns validation errors for invalid params' do
      invalid_params = { user: { email: 'bad-email', password: 'short', password_confirmation: 'miss' } }

      post '/api/v1/auth/register', params: invalid_params.to_json, headers: json_headers

      expect(response).to have_http_status(:unprocessable_content)
      expect(parsed_body['errors']).to be_present
    end
  end

  describe 'POST /api/v1/auth/login' do
    let!(:user) { create(:user, email: 'login@example.com', password: 'Password123!', password_confirmation: 'Password123!') }

    it 'logs in with valid credentials' do
      post '/api/v1/auth/login', params: { user: { email: user.email, password: 'Password123!' } }.to_json, headers: json_headers

      expect(response).to have_http_status(:ok)
      expect(parsed_body['token']).to be_present
    end

    it 'rejects invalid credentials' do
      post '/api/v1/auth/login', params: { user: { email: user.email, password: 'WrongPassword' } }.to_json, headers: json_headers

      expect(response).to have_http_status(:unauthorized)
      expect(parsed_body['error']).to eq('Invalid email or password')
    end
  end

  describe 'authentication on protected routes' do
    it 'returns unauthorized without a token' do
      post '/api/v1/courses', params: { course: attributes_for(:course) }.to_json, headers: json_headers

      expect(response).to have_http_status(:unauthorized)
    end
  end

  def parsed_body
    JSON.parse(response.body)
  end

  def json_headers
    {
      'ACCEPT' => 'application/json',
      'CONTENT_TYPE' => 'application/json'
    }
  end
end