RSpec.describe 'API V1 Admin Student Detail', type: :request do
  it 'returns a student detail payload for admins' do
    admin = create(:user, :admin)
    student = create(:user, :student)

    get "/api/v1/admin/students/#{student.id}/details", headers: auth_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.dig('student', 'id')).to eq(student.id)
  end

  it 'rejects students' do
    student = create(:user, :student)

    get "/api/v1/admin/students/#{student.id}/details", headers: auth_headers_for(student)

    expect(response).to have_http_status(:forbidden)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end