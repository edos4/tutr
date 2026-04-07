RSpec.describe 'Admin Theme', type: :request do
  let(:super_admin) { create(:user, :super_admin, theme_preference: :system) }

  it 'renders selected theme on the admin dashboard' do
    get '/admin/dashboard', headers: html_headers_for(super_admin)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('theme-toggle')
    expect(response.body).to include('data-theme="light"')
    expect(response.body).to include('Logout')
  end

  it 'persists theme across admin pages' do
    patch '/dashboard/theme', params: { theme: 'dark' }, headers: html_headers_for(super_admin)

    get '/admin/ai_model_settings', headers: html_headers_for(super_admin)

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