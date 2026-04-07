RSpec.describe 'API V1 Course Modules', type: :request do
  describe 'CRUD and reorder' do
    let(:teacher) { create(:user, :teacher) }
    let(:student) { create(:user, :student) }
    let(:course) { create(:course, :published, creator: teacher) }

    it 'creates a module for an authorized manager' do
      expect do
        post "/api/v1/courses/#{course.id}/modules",
             params: { course_module: { title: 'Foundations', description: 'Start here' } }.to_json,
             headers: auth_headers_for(teacher)
      end.to change(CourseModule, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(parsed_body.dig('module', 'position')).to eq(1)
    end

    it 'rejects module creation for a student' do
      post "/api/v1/courses/#{course.id}/modules",
           params: { course_module: { title: 'Forbidden' } }.to_json,
           headers: auth_headers_for(student)

      expect(response).to have_http_status(:forbidden)
    end

    it 'lists modules nested under the course' do
      first_module = create(:course_module, course: course, position: 1)
      second_module = create(:course_module, course: course, position: 2)

      get "/api/v1/courses/#{course.id}/modules", headers: json_headers

      expect(response).to have_http_status(:ok)
      expect(parsed_body.fetch('modules').map { |item| item['id'] }).to eq([first_module.id, second_module.id])
    end

    it 'updates module positions through the reorder endpoint' do
      first_module = create(:course_module, course: course, position: 1)
      second_module = create(:course_module, course: course, position: 2)

      patch "/api/v1/courses/#{course.id}/modules/reorder",
            params: { ordered_ids: [second_module.id, first_module.id] }.to_json,
            headers: auth_headers_for(teacher)

      expect(response).to have_http_status(:ok)
      expect(first_module.reload.position).to eq(2)
      expect(second_module.reload.position).to eq(1)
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