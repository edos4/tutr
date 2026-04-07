RSpec.describe 'API V1 Accountability', type: :request do
  let(:student) { create(:user, :student) }
  let(:course) { create(:course, :published) }
  let(:course_module) { create(:course_module, course: course) }
  let!(:lesson) { create(:lesson, course_module: course_module, due_offset_days: 1) }

  it 'returns schedule status for an enrolled user' do
    enrollment = create(:enrollment, user: student, course: course, enrolled_at: 4.days.ago)
    create(:lesson_progress, user: student, lesson: lesson, status: :in_progress, due_at: 2.days.ago)

    get "/api/v1/courses/#{course.id}/schedule", headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body).to include('behind_schedule' => true, 'overdue_count' => 1)
    expect(enrollment.reload.behind_schedule).to be(true)
  end

  it 'returns forbidden for a non-enrolled user' do
    get "/api/v1/courses/#{course.id}/schedule", headers: auth_headers_for(student)

    expect(response).to have_http_status(:forbidden)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end