RSpec.describe 'API V1 Questions', type: :request do
  let(:teacher) { create(:user, :teacher) }
  let(:admin) { create(:user, :admin) }
  let(:student) { create(:user, :student) }
  let(:course) { create(:course, :published, creator: teacher) }
  let(:course_module) { create(:course_module, course: course) }
  let(:lesson) { create(:lesson, course_module: course_module) }

  describe 'GET /questions' do
    it 'excludes is_correct for students' do
      question = create(:question, lesson: lesson)
      create(:choice, question: question, is_correct: true, body: 'Correct')
      create(:choice, question: question, is_correct: false, body: 'Wrong')

      get "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions", headers: auth_headers_for(student)

      expect(response).to have_http_status(:ok)
      expect(parsed_body.dig('questions', 0, 'choices', 0)).not_to have_key('is_correct')
    end

    it 'includes is_correct for admins' do
      question = create(:question, lesson: lesson)
      create(:choice, question: question, is_correct: true, body: 'Correct')

      get "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions", headers: auth_headers_for(admin)

      expect(response).to have_http_status(:ok)
      expect(parsed_body.dig('questions', 0, 'choices', 0)).to have_key('is_correct')
    end
  end

  describe 'CRUD as admin or teacher' do
    let(:params) do
      {
        question: {
          body: 'Which choice is right?',
          question_type: 'mcq',
          topic: 'Associations',
          position: 1,
          explanation: 'Review belongs_to and has_many.'
        },
        choices: [
          { body: 'Use belongs_to on the child', is_correct: true },
          { body: 'Use has_many on both sides only', is_correct: false }
        ]
      }
    end

    it 'creates a question as a teacher manager' do
      expect do
        post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions",
             params: params.to_json,
             headers: auth_headers_for(teacher)
      end.to change(Question, :count).by(1)

      expect(response).to have_http_status(:created)
    end

    it 'rejects question creation as a student' do
      post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions",
           params: params.to_json,
           headers: auth_headers_for(student)

      expect(response).to have_http_status(:forbidden)
    end
  end

  def parsed_body
    JSON.parse(response.body)
  end
end