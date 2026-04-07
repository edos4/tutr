RSpec.describe 'Dashboard Queries', type: :request do
  let(:student) { create(:user, :student) }

  it 'keeps student dashboard queries under threshold for a populated account' do
    3.times do
      course = create(:course, :published)
      course_module = create(:course_module, course: course)
      create(:enrollment, :paid, user: student, course: course)

      5.times do |index|
        lesson = create(:lesson, course_module: course_module, position: index + 1)
        create(:lesson_progress, user: student, lesson: lesson, status: index.even? ? :completed : :in_progress, completed_at: index.even? ? 1.day.ago : nil)
      end
    end

    10.times do |index|
      create(:student_weakness, user: student, topic: "Topic #{index}", error_count: 3, last_triggered_at: index.hours.ago)
    end

    get '/api/v1/dashboard', headers: auth_headers_for(student)

    query_count = count_queries do
      get '/api/v1/dashboard', headers: auth_headers_for(student)
    end

    expect(response).to have_http_status(:ok)
    expect(query_count).to be < 15
  end
end