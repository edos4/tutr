RSpec.describe 'API V1 Admin Course Analytics', type: :request do
  it 'returns analytics for admins' do
    admin = create(:user, :admin)
    course = create(:course, :published)

    get "/api/v1/admin/courses/#{course.id}/analytics", headers: auth_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.dig('course', 'id')).to eq(course.id)
  end

  it 'allows a teacher to access their own course analytics' do
    teacher = create(:user, :teacher)
    course = create(:course, :published, creator: teacher)

    get "/api/v1/admin/courses/#{course.id}/analytics", headers: auth_headers_for(teacher)

    expect(response).to have_http_status(:ok)
  end

  it 'prevents a teacher from accessing another teachers course analytics' do
    teacher = create(:user, :teacher)
    other_teacher = create(:user, :teacher)
    course = create(:course, :published, creator: other_teacher)

    get "/api/v1/admin/courses/#{course.id}/analytics", headers: auth_headers_for(teacher)

    expect(response).to have_http_status(:forbidden)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end