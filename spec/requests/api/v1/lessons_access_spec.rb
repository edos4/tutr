RSpec.describe 'API V1 Lesson Access', type: :request do
  let(:teacher) { create(:user, :teacher) }
  let(:course) { create(:course, :published, creator: teacher) }
  let(:course_module) { create(:course_module, course: course) }
  let(:preview_lesson) { create(:lesson, :preview, course_module: course_module, position: 1) }
  let(:paid_lesson) { create(:lesson, course_module: course_module, is_preview: false, position: 2) }

  it 'allows preview access for anyone' do
    get "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{preview_lesson.id}", headers: json_headers

    expect(response).to have_http_status(:ok)
  end

  it 'denies paid lesson access for a free enrolled user with upgrade message' do
    student = create(:user, :student)
    create(:enrollment, user: student, course: course, paid: false)

    get "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{paid_lesson.id}", headers: auth_headers_for(student)

    expect(response).to have_http_status(:forbidden)
    expect(parsed_body['error']).to eq('Upgrade your plan or purchase access to continue beyond preview lessons')
  end

  it 'allows paid lesson access for a paid enrolled user' do
    student = create(:user, :student)
    create(:enrollment, :paid, user: student, course: course)

    get "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{paid_lesson.id}", headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
  end

  def parsed_body
    JSON.parse(response.body)
  end

  def json_headers
    {
      'ACCEPT' => 'application/json',
      'CONTENT_TYPE' => 'application/json'
    }
  end
end