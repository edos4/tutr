RSpec.describe 'API V1 Course Generation', type: :request do
  describe 'POST /api/v1/courses/:id/generate' do
    let(:teacher) { create(:user, :teacher) }
    let(:admin) { create(:user, :admin) }
    let(:student) { create(:user, :student) }
    let(:course) { create(:course, creator: teacher) }

    it 'returns accepted and enqueues the job for an admin' do
      expect do
        post "/api/v1/courses/#{course.id}/generate", headers: auth_headers_for(admin)
      end.to have_enqueued_job(Ai::GenerateCurriculumJob).with(course.id)

      expect(response).to have_http_status(:accepted)
      expect(parsed_body['generation_status']).to eq('pending')
    end

    it 'rejects a student' do
      post "/api/v1/courses/#{course.id}/generate", headers: auth_headers_for(student)

      expect(response).to have_http_status(:forbidden)
    end

    it 'returns not found for a missing course' do
      post '/api/v1/courses/999999/generate', headers: auth_headers_for(admin)

      expect(response).to have_http_status(:not_found)
    end
  end

  def parsed_body
    JSON.parse(response.body)
  end
end