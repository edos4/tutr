RSpec.describe 'Admin Queries', type: :request do
  let(:admin) { create(:user, :admin) }

  it 'keeps admin dashboard queries under threshold for a populated platform' do
    course = create(:course, :published)
    course_module = create(:course_module, course: course)
    lessons = Array.new(4) { |index| create(:lesson, course_module: course_module, position: index + 1) }

    50.times do |index|
      student = create(:user, :student)
      create(:enrollment, user: student, course: course, status: index.even? ? :active : :completed, paid: true)
      lessons.each_with_index do |lesson, lesson_index|
        status = lesson_index <= (index % lessons.size) ? :completed : :in_progress
        create(:lesson_progress, user: student, lesson: lesson, status: status, completed_at: status == :completed ? 1.day.ago : nil)
      end
    end

    get '/api/v1/admin/dashboard', headers: auth_headers_for(admin)

    query_count = count_queries do
      get '/api/v1/admin/dashboard', headers: auth_headers_for(admin)
    end

    expect(response).to have_http_status(:ok)
    expect(query_count).to be < 20
  end

  it 'keeps per-course analytics queries under threshold' do
    course = create(:course, :published)
    course_module = create(:course_module, course: course)
    lesson = create(:lesson, course_module: course_module, position: 1)
    question = create(:question, lesson: lesson, topic: 'Routing Basics')

    20.times do |index|
      student = create(:user, :student)
      create(:enrollment, user: student, course: course, status: :active, paid: true)
      create(:lesson_progress, user: student, lesson: lesson, status: index.even? ? :completed : :in_progress, completed_at: index.even? ? 1.day.ago : nil)
      create(:student_weakness, user: student, topic: question.topic, error_count: index + 1)
    end

    get "/api/v1/admin/courses/#{course.id}/analytics", headers: auth_headers_for(admin)

    query_count = count_queries do
      get "/api/v1/admin/courses/#{course.id}/analytics", headers: auth_headers_for(admin)
    end

    expect(response).to have_http_status(:ok)
    expect(query_count).to be < 10
  end
end