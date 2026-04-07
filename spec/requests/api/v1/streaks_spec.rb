RSpec.describe 'API V1 Streaks', type: :request do
  let(:student) { create(:user, :student) }

  it 'returns the current user streak data' do
    create(:streak, user: student, current_streak: 4, longest_streak: 7, last_activity_date: Date.current)

    get '/api/v1/streaks', headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body).to eq(
      'streak' => {
        'current_streak' => 4,
        'longest_streak' => 7,
        'last_activity_date' => Date.current.to_s
      }
    )
  end

  def parsed_body
    JSON.parse(response.body)
  end
end