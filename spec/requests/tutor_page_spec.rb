RSpec.describe 'Tutor Page', type: :request do
  let(:student) { create(:user, :student, theme_preference: :system) }

  it 'renders the tutor interface with theme toggle and recent history' do
    lesson = create(:lesson, title: 'Controllers and Routes')
    create(:enrollment, :paid, user: student, course: lesson.course_module.course)
    create(:ai_tutor_log, :completed, user: student, lesson: lesson, prompt: 'How do I debug nested routes?', response: 'Trace the route helper and inspect params first.')

    get '/tutor', headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Student Tutor')
    expect(response.body).to include('theme-toggle')
    expect(response.body).to include('data-theme="light"')
    expect(response.body).to include('How do I debug nested routes?')
    expect(response.body).to include('/api/v1/tutor/ask')
  end

  it 'embeds an API token when the tutor page is reached through website cookie auth' do
    post '/login', params: {
      user: {
        email: student.email,
        password: 'Password123!'
      }
    }

    get '/tutor'

    expect(response).to have_http_status(:ok)
    expect(response.body).to match(/data-token="[^"]+"/)
  end

  it 'requires authentication' do
    get '/tutor'

    expect(response).to have_http_status(:unauthorized)
  end

  def html_headers_for(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    {
      'ACCEPT' => 'text/html',
      'Authorization' => "Bearer #{token}"
    }
  end
end