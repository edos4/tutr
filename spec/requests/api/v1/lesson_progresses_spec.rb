RSpec.describe 'API V1 Lesson Progresses', type: :request do
  let(:student) { create(:user, :student) }
  let(:lesson) { create(:lesson) }

  it 'updates a lesson progress status' do
    patch "/api/v1/lessons/#{lesson.id}/progress",
          params: { progress: { status: 'completed' } }.to_json,
          headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(student.lesson_progresses.find_by!(lesson: lesson).status).to eq('completed')
  end

  it 'rejects invalid statuses' do
    patch "/api/v1/lessons/#{lesson.id}/progress",
          params: { progress: { status: 'unknown' } }.to_json,
          headers: auth_headers_for(student)

    expect(response).to have_http_status(:unprocessable_content)
  end
end