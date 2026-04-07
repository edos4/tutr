RSpec.describe 'Dashboard Theme', type: :request do
  let(:student) { create(:user, :student, theme_preference: :system) }

  it 'renders the theme toggle control and default theme when no preference exists' do
    get '/dashboard', headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('theme-toggle')
    expect(response.body).to include('data-theme="light"')
  end

  it 'switching theme updates persisted preference for authenticated users' do
    patch '/dashboard/theme', params: { theme: 'dark' }, headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(student.reload.theme_preference).to eq('dark')
  end

  it 'subsequent requests render the selected theme' do
    student.update!(theme_preference: :dark)

    get '/dashboard', headers: html_headers_for(student)

    expect(response.body).to include('data-theme="dark"')
  end

  def html_headers_for(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    {
      'ACCEPT' => 'text/html',
      'Authorization' => "Bearer #{token}"
    }
  end
end