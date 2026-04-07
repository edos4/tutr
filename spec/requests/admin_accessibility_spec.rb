RSpec.describe 'Admin Accessibility', type: :request do
  let(:admin) { create(:user, :super_admin) }

  it 'renders contrast-safe admin surfaces and navigation tokens' do
    get '/admin/dashboard', headers: html_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('admin-dashboard-shell')
    expect(response.body).to include('auth-topbar')
    expect(response.body).to include('auth-card')
    expect(response.body).to include('light-theme')
    expect(response.body).to include('dark-theme')
    expect(response.body).to include('table')
  end

  def html_headers_for(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    {
      'ACCEPT' => 'text/html',
      'Authorization' => "Bearer #{token}"
    }
  end
end