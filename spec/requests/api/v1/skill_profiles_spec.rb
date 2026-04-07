RSpec.describe 'API V1 Skill Profile', type: :request do
  it 'returns the current user skill profile' do
    student = create(:user, :student)
    create(:skill_profile, user: student)

    get '/api/v1/skill_profile', headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body).dig('skill_profile', 'overall_level')).to be_present
  end

  it 'rejects unauthenticated requests' do
    get '/api/v1/skill_profile', headers: { 'ACCEPT' => 'application/json' }

    expect(response).to have_http_status(:unauthorized)
  end
end