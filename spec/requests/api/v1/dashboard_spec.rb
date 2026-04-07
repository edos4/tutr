RSpec.describe 'API V1 Dashboard', type: :request do
  let(:student) { create(:user, :student) }
  let(:other_student) { create(:user, :student) }
  let(:course) { create(:course, :published) }
  let(:course_module) { create(:course_module, course: course) }
  let!(:lesson_one) { create(:lesson, course_module: course_module, position: 1, title: 'Intro') }
  let!(:lesson_two) { create(:lesson, course_module: course_module, position: 2, title: 'Deploy') }

  before do
    create(:enrollment, :paid, user: student, course: course, behind_schedule: true)
    create(:lesson_progress, :completed, user: student, lesson: lesson_one, completed_at: 1.day.ago)
    create(:lesson_progress, user: student, lesson: lesson_two, status: :in_progress, due_at: 1.day.from_now)
    question = create(:question, lesson: lesson_one, topic: 'Active Record Associations')
    create(:answer, :incorrect, user: student, question: question, answered_at: 2.hours.ago)
    create(:student_weakness, :critical, user: student, topic: 'Active Record Associations')
    create(:ai_content,
           cache_key: Ai::RemediationEngine.cache_key_for(user_id: student.id, topic: 'Active Record Associations', error_count: 3),
           content_type: :remediation,
           body: '{"explanation":"Review ownership."}')
    create(:streak, user: student, current_streak: 4, longest_streak: 7, last_activity_date: Date.current)

    create(:enrollment, user: other_student)
  end

  it 'returns the full dashboard structure for an authenticated student' do
    get '/api/v1/dashboard', headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.keys).to contain_exactly('user', 'enrollments', 'weaknesses', 'recent_activity')
    expect(parsed_body.dig('user', 'plan')).to eq('free')
    expect(parsed_body.fetch('enrollments').first).to include('progress_percentage', 'behind_schedule', 'overdue_lessons', 'next_lesson')
    expect(parsed_body.fetch('weaknesses').first).to include('topic' => 'Active Record Associations', 'remediation_available' => true)
  end

  it 'returns unauthorized for unauthenticated requests' do
    get '/api/v1/dashboard'

    expect(response).to have_http_status(:unauthorized)
  end

  it 'does not include other students data' do
    get '/api/v1/dashboard', headers: auth_headers_for(student)

    enrollments = parsed_body.fetch('enrollments')
    expect(enrollments.map { |enrollment| enrollment.dig('course', 'id') }).to contain_exactly(course.id)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end