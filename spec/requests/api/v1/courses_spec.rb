RSpec.describe 'API V1 Courses', type: :request do
  describe 'GET /api/v1/courses' do
    it 'returns only published courses' do
      published_course = create(:course, published: true)
      create(:course, published: false)

      get '/api/v1/courses', headers: json_headers

      expect(response).to have_http_status(:ok)
      expect(parsed_body.fetch('courses').map { |course| course['id'] }).to contain_exactly(published_course.id)
    end
  end

  describe 'GET /api/v1/courses/:id' do
    it 'returns course details' do
      course = create(:course, published: true)

      get "/api/v1/courses/#{course.id}", headers: json_headers

      expect(response).to have_http_status(:ok)
      expect(parsed_body.dig('course', 'id')).to eq(course.id)
      expect(parsed_body.dig('course', 'title')).to eq(course.title)
    end
  end

  describe 'POST /api/v1/courses' do
    let(:course_params) { { course: attributes_for(:course) } }

    it 'creates a course as an admin' do
      admin = create(:user, :admin)

      expect do
        post '/api/v1/courses', params: course_params.to_json, headers: auth_headers_for(admin)
      end.to change(Course, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it 'creates a course as a super admin' do
      super_admin = create(:user, :super_admin)

      expect do
        post '/api/v1/courses', params: course_params.to_json, headers: auth_headers_for(super_admin)
      end.to change(Course, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it 'creates a course as a teacher assigned by an admin' do
      teacher = create(:user, :managed_teacher)

      expect do
        post '/api/v1/courses', params: course_params.to_json, headers: auth_headers_for(teacher)
      end.to change(Course, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it 'rejects creation as an unassigned teacher' do
      teacher = create(:user, :teacher)

      post '/api/v1/courses', params: course_params.to_json, headers: auth_headers_for(teacher)

      expect(response).to have_http_status(:forbidden)
    end

    it 'rejects creation as a student' do
      student = create(:user, :student)

      post '/api/v1/courses', params: course_params.to_json, headers: auth_headers_for(student)

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe 'PATCH /api/v1/courses/:id' do
    it 'updates a course as the teacher owner' do
      teacher = create(:user, :teacher)
      course = create(:course, creator: teacher)

      patch "/api/v1/courses/#{course.id}",
            params: { course: { title: 'Updated Title' } }.to_json,
            headers: auth_headers_for(teacher)

      expect(response).to have_http_status(:ok)
      expect(course.reload.title).to eq('Updated Title')
    end
  end

  describe 'DELETE /api/v1/courses/:id' do
    it 'rejects deletion by a non-admin user' do
      student = create(:user, :student)
      course = create(:course)

      delete "/api/v1/courses/#{course.id}", headers: auth_headers_for(student)

      expect(response).to have_http_status(:forbidden)
      expect(Course.exists?(course.id)).to be(true)
    end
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