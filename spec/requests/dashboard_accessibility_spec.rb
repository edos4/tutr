RSpec.describe 'Dashboard Accessibility', type: :request do
  let(:student) { create(:user, :student) }

  it 'renders contrast-safe theme classes and semantic containers' do
    get '/dashboard', headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('dashboard-shell')
    expect(response.body).to include('light-theme')
    expect(response.body).to include('dark-theme')
    expect(response.body).to include('bg-slate-900/70')
    expect(response.body).to include('text-slate-100')
  end

  def html_headers_for(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    {
      'ACCEPT' => 'text/html',
      'Authorization' => "Bearer #{token}"
    }
  end
end