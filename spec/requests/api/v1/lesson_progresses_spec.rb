RSpec.describe 'API V1 Lesson Progresses', type: :request do
  let(:student) { create(:user, :student) }
  let(:teacher) { create(:user, :teacher) }
  let(:course) { create(:course, :published, creator: teacher) }
  let(:course_module) { create(:course_module, course: course, position: 1) }
  let(:lesson) { create(:lesson, course_module: course_module, position: 1, is_preview: false) }

  it 'updates a lesson progress status' do
    create(:enrollment, :paid, user: student, course: course)

    patch "/api/v1/lessons/#{lesson.id}/progress",
          params: { progress: { status: 'completed' } }.to_json,
          headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(student.lesson_progresses.find_by!(lesson: lesson).status).to eq('completed')
  end

  it 'rejects invalid statuses' do
    create(:enrollment, :paid, user: student, course: course)

    patch "/api/v1/lessons/#{lesson.id}/progress",
          params: { progress: { status: 'unknown' } }.to_json,
          headers: auth_headers_for(student)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'forbids updating inaccessible lessons' do
    patch "/api/v1/lessons/#{lesson.id}/progress",
          params: { progress: { status: 'completed' } }.to_json,
          headers: auth_headers_for(student)

    expect(response).to have_http_status(:forbidden)
  end
end