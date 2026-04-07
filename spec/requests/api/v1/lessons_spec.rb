RSpec.describe 'API V1 Lessons', type: :request do
  describe 'CRUD and reorder' do
    let(:teacher) { create(:user, :teacher) }
    let(:student) { create(:user, :student) }
    let(:course) { create(:course, :published, creator: teacher) }
    let(:course_module) { create(:course_module, course: course) }

    it 'creates a lesson nested under a module' do
      expect do
        post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons",
             params: { lesson: { title: 'Kickoff', body: 'Do the first concrete thing.', is_preview: true, due_offset_days: 1 } }.to_json,
             headers: auth_headers_for(teacher)
      end.to change(Lesson, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(parsed_body.dig('lesson', 'position')).to eq(1)
      expect(parsed_body.dig('lesson', 'is_preview')).to be(true)
    end

    it 'respects the preview flag in responses' do
      preview_lesson = create(:lesson, :preview, course_module: course_module, position: 1)

      get "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{preview_lesson.id}", headers: json_headers

      expect(response).to have_http_status(:ok)
      expect(parsed_body.dig('lesson', 'is_preview')).to be(true)
    end

    it 'rejects lesson creation for a student' do
      post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons",
           params: { lesson: { title: 'Blocked' } }.to_json,
           headers: auth_headers_for(student)

      expect(response).to have_http_status(:forbidden)
    end

    it 'reorders lessons within the module' do
      first_lesson = create(:lesson, course_module: course_module, position: 1)
      second_lesson = create(:lesson, course_module: course_module, position: 2)

      patch "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/reorder",
            params: { ordered_ids: [second_lesson.id, first_lesson.id] }.to_json,
            headers: auth_headers_for(teacher)

      expect(response).to have_http_status(:ok)
      expect(first_lesson.reload.position).to eq(2)
      expect(second_lesson.reload.position).to eq(1)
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