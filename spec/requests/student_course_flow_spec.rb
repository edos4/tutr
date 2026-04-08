RSpec.describe 'Student course flow', type: :request do
  let(:teacher) { create(:user, :teacher) }
  let(:student) { create(:user, :student, plan: :pro) }
  let(:course) { create(:course, :published, creator: teacher, title: 'Ruby Foundations', description: 'Learn Ruby by shipping features.', outcome: 'Build a small Rails feature') }
  let!(:course_module) { create(:course_module, course: course, title: 'Core Syntax', position: 1) }
  let!(:preview_lesson) { create(:lesson, :preview, course_module: course_module, position: 1, title: 'Ruby Preview', body: 'Preview the basics before enrolling.') }
  let!(:full_lesson) { create(:lesson, course_module: course_module, position: 2, title: 'Blocks and Iterators', body: 'Use iterators to shape clean control flow.') }
  let!(:question) do
    build(:question, :without_choices, lesson: full_lesson, body: 'What do blocks let you pass into a method?', explanation: 'Blocks let you pass behavior into a method call.').tap do |record|
      record.choices.build(body: 'Only class names', is_correct: false)
      record.choices.build(body: 'Reusable behavior', is_correct: true)
      record.save!
    end
  end

  it 'renders the published catalog and course detail pages' do
    create(:course, title: 'Hidden Draft')

    get '/courses', headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Ruby Foundations')
    expect(response.body).not_to include('Hidden Draft')

    get "/courses/#{course.id}", headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Learn Ruby by shipping features.')
    expect(response.body).to include('Ruby Preview')
    expect(response.body).to include('Enroll Now')
  end

  it 'enrolls from the HTML course page and refreshes the dashboard data immediately' do
    get '/dashboard', headers: html_headers_for(student)

    post "/courses/#{course.id}/enroll", params: { goal: 'build_saas' }, headers: html_headers_for(student)

    expect(response).to redirect_to("/courses/#{course.id}")
    expect(student.enrollments.find_by(course: course)).to be_present

    get '/dashboard', headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Ruby Foundations')
  end

  it 'lets an enrolled student open a lesson and mark it completed' do
    create(:enrollment, user: student, course: course, goal: :build_saas, paid: false)

    get '/dashboard', headers: html_headers_for(student)
    get "/courses/#{course.id}/lessons/#{full_lesson.id}", headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Blocks and Iterators')
    expect(response.body).to include('Mark Completed')

    patch "/courses/#{course.id}/lessons/#{full_lesson.id}/progress",
          params: { progress: { status: 'completed' } },
          headers: html_headers_for(student)

    expect(response).to redirect_to("/courses/#{course.id}/lessons/#{full_lesson.id}")
    expect(student.lesson_progresses.find_by!(lesson: full_lesson)).to be_completed

    get '/dashboard', headers: html_headers_for(student)

    expect(response.body).to include('Ruby Foundations')
    expect(response.body).to include('50%')
  end

  it 'lets an enrolled student answer knowledge checks from the lesson page' do
    create(:enrollment, user: student, course: course, goal: :build_saas, paid: false)
    correct_choice = question.choices.find_by!(body: 'Reusable behavior')

    get "/courses/#{course.id}/lessons/#{full_lesson.id}", headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Submit Answer')
    expect(response.body).to include('Reusable behavior')

    expect do
      post "/courses/#{course.id}/lessons/#{full_lesson.id}/questions/#{question.id}/answer",
           params: { choice_id: correct_choice.id },
           headers: html_headers_for(student)
    end.to change(Answer, :count).by(1)

    expect(response).to redirect_to("/courses/#{course.id}/lessons/#{full_lesson.id}#question-#{question.id}")

    get "/courses/#{course.id}/lessons/#{full_lesson.id}", headers: html_headers_for(student)

    expect(response.body).to include('Latest result:')
    expect(response.body).to include('Correct')
    expect(response.body).to include('Blocks let you pass behavior into a method call.')
  end

  it 'redirects free students back to the course page for locked lessons' do
    free_student = create(:user, :student, plan: :free)
    create(:enrollment, user: free_student, course: course, goal: :build_saas, paid: false)

    get "/courses/#{course.id}/lessons/#{full_lesson.id}", headers: html_headers_for(free_student)

    expect(response).to redirect_to("/courses/#{course.id}")
  end

  def html_headers_for(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    {
      'ACCEPT' => 'text/html',
      'Authorization' => "Bearer #{token}"
    }
  end
end