RSpec.describe 'API V1 Adaptive', type: :request do
  it 'returns a difficulty recommendation' do
    student = create(:user, :student)
    course = create(:course, :published)
    enrollment = create(:enrollment, :paid, user: student, course: course)
    course_module = create(:course_module, course: course)
    lesson = create(:lesson, course_module: course_module, is_preview: false)
    question = create(:question, lesson: lesson, topic: 'Active Record')
    create(:lesson_progress, user: student, lesson: lesson, status: :in_progress, due_at: enrollment.enrolled_at)
    5.times { create(:answer, :incorrect, user: student, question: question) }

    get "/api/v1/lessons/#{lesson.id}/adaptive", headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body).dig('adaptive', 'recommendation')).to eq('easier')
  end
end