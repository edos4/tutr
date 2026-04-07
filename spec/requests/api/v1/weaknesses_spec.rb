RSpec.describe 'API V1 Weaknesses', type: :request do
  let(:student) { create(:user, :student) }
  let(:other_student) { create(:user, :student) }
  let(:course) { create(:course, :published) }
  let(:course_module) { create(:course_module, course: course) }
  let!(:lesson) { create(:lesson, course_module: course_module) }
  let!(:question) { create(:question, lesson: lesson, topic: 'Active Record Associations') }

  before do
    create(:student_weakness, user: student, topic: 'Active Record Associations', error_count: 3, last_triggered_at: 1.hour.ago)
    create(:student_weakness, user: student, topic: 'Routing Basics', error_count: 1, last_triggered_at: 1.day.ago)
    create(:student_weakness, user: other_student, topic: 'Leaky Topic', error_count: 10, last_triggered_at: Time.current)
  end

  it 'returns current user weaknesses ranked for index' do
    get '/api/v1/weaknesses', headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.fetch('weaknesses').map { |weakness| weakness['topic'] }).to eq(['Active Record Associations', 'Routing Basics'])
  end

  it 'filters weaknesses by course' do
    get "/api/v1/weaknesses/by_course/#{course.id}", headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.fetch('weaknesses').map { |weakness| weakness['topic'] }).to eq(['Active Record Associations'])
  end

  it 'returns unauthorized when not signed in' do
    get '/api/v1/weaknesses'

    expect(response).to have_http_status(:unauthorized)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end