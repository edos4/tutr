RSpec.describe 'API V1 Admin Dashboard', type: :request do
  it 'returns platform metrics for admins' do
    admin = create(:user, :admin)
    create(:enrollment, status: :active)

    get '/api/v1/admin/dashboard', headers: auth_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.keys).to contain_exactly('platform', 'courses')
    expect(parsed_body.dig('platform', 'active_enrollments')).to be >= 1
  end

  it 'rejects students' do
    student = create(:user, :student)

    get '/api/v1/admin/dashboard', headers: auth_headers_for(student)

    expect(response).to have_http_status(:forbidden)
  end

  it 'rejects teachers' do
    teacher = create(:user, :teacher)

    get '/api/v1/admin/dashboard', headers: auth_headers_for(teacher)

    expect(response).to have_http_status(:forbidden)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end