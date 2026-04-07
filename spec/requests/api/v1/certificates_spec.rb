RSpec.describe 'API V1 Certificates', type: :request do
  it 'queues certificate issuance for a completed course' do
    student = create(:user, :student)
    course = create(:course, :published)
    create(:enrollment, :paid, user: student, course: course)
    course_module = create(:course_module, course: course)
    lesson = create(:lesson, course_module: course_module)
    question = create(:question, lesson: lesson)
    create(:lesson_progress, user: student, lesson: lesson, status: :completed, completed_at: Time.current)
    create(:answer, :correct, user: student, question: question)

    get "/api/v1/courses/#{course.id}/certificate", headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body).dig('certificate', 'status')).to eq('pending')
    expect(enqueued_jobs.map { |job| job[:job] }).to include(Certificates::IssueCertificateJob)
  end

  it 'returns 422 for an incomplete course' do
    student = create(:user, :student)
    course = create(:course, :published)
    create(:enrollment, :paid, user: student, course: course)

    get "/api/v1/courses/#{course.id}/certificate", headers: auth_headers_for(student)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'verifies an issued certificate publicly' do
    certificate = create(:certificate, :issued)

    get "/api/v1/certificates/verify/#{certificate.certificate_uid}", headers: { 'ACCEPT' => 'application/json' }

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body).dig('certificate', 'uid')).to eq(certificate.certificate_uid)
  end
end