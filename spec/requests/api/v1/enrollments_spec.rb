RSpec.describe 'API V1 Enrollments', type: :request do
  let(:student) { create(:user, :student) }
  let(:course) { create(:course, :published) }

  describe 'POST /api/v1/courses/:id/enroll' do
    it 'creates an enrollment' do
      expect do
        post "/api/v1/courses/#{course.id}/enroll", params: { goal: 'build_saas' }.to_json, headers: auth_headers_for(student)
      end.to change(Enrollment, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(parsed_body.dig('enrollment', 'goal')).to eq('build_saas')
    end

    it 'applies a voucher during enrollment and grants paid access' do
      admin = create(:user, :admin)
      voucher = create(:voucher, course: course, created_by: admin, code: 'COURSE-FREE')

      post "/api/v1/courses/#{course.id}/enroll",
           params: { goal: 'build_saas', voucher_code: voucher.code }.to_json,
           headers: auth_headers_for(student)

      expect(response).to have_http_status(:created)
      expect(parsed_body.dig('enrollment', 'paid')).to be(true)
      expect(parsed_body.dig('enrollment', 'voucher_code')).to eq('COURSE-FREE')
    end

    it 'returns unprocessable for duplicate enrollment' do
      create(:enrollment, user: student, course: course)

      post "/api/v1/courses/#{course.id}/enroll", params: { goal: 'build_saas' }.to_json, headers: auth_headers_for(student)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'GET /api/v1/enrollments' do
    it 'lists only the current user enrollments' do
      own = create(:enrollment, user: student)
      create(:enrollment)

      get '/api/v1/enrollments', headers: auth_headers_for(student)

      expect(response).to have_http_status(:ok)
      expect(parsed_body.fetch('enrollments').map { |enrollment| enrollment['id'] }).to contain_exactly(own.id)
    end
  end

  describe 'PATCH /api/v1/enrollments/:id' do
    it 'pauses and resumes an enrollment' do
      enrollment = create(:enrollment, user: student, status: :active)

      patch "/api/v1/enrollments/#{enrollment.id}", params: { enrollment: { status: 'paused' } }.to_json, headers: auth_headers_for(student)

      expect(response).to have_http_status(:ok)
      expect(enrollment.reload.status).to eq('paused')

      patch "/api/v1/enrollments/#{enrollment.id}", params: { enrollment: { status: 'active' } }.to_json, headers: auth_headers_for(student)

      expect(response).to have_http_status(:ok)
      expect(enrollment.reload.status).to eq('active')
    end
  end

  def parsed_body
    JSON.parse(response.body)
  end
end