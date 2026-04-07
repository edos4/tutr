RSpec.describe 'API V1 Progress', type: :request do
  let(:student) { create(:user, :student) }
  let(:course) { create(:course, :published) }
  let(:course_module) { create(:course_module, course: course) }
  let!(:lesson_one) { create(:lesson, course_module: course_module, position: 1, title: 'Setup') }
  let!(:lesson_two) { create(:lesson, course_module: course_module, position: 2, title: 'Deploy') }

  before do
    create(:lesson_progress, :completed, user: student, lesson: lesson_one)
    create(:lesson_progress, user: student, lesson: lesson_two, status: :in_progress)
  end

  it 'returns the course progress percentage and lesson statuses' do
    get "/api/v1/courses/#{course.id}/progress", headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body['progress_percentage']).to eq(50)
    expect(parsed_body['lessons']).to contain_exactly(
      a_hash_including('id' => lesson_one.id, 'title' => 'Setup', 'status' => 'completed'),
      a_hash_including('id' => lesson_two.id, 'title' => 'Deploy', 'status' => 'in_progress')
    )
  end

  it 'returns unauthorized when not signed in' do
    get "/api/v1/courses/#{course.id}/progress"

    expect(response).to have_http_status(:unauthorized)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end