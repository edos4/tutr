RSpec.describe 'Admin HTML Pages', type: :request do
  it 'renders the certificate review page for admins' do
    admin = create(:user, :admin, theme_preference: :system)
    create(:certificate, :issued)

    get '/admin/certificates', headers: html_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Certificate Review')
    expect(response.body).to include('Credential Operations')
  end

  it 'renders the voucher management page for admins' do
    admin = create(:user, :admin, theme_preference: :system)
    create(:voucher, created_by: admin)

    get '/admin/vouchers', headers: html_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Voucher Management')
    expect(response.body).to include('/api/v1/admin/vouchers')
  end

  it 'renders principal management for super admins' do
    super_admin = create(:user, :super_admin, theme_preference: :system)
    create(:user, :admin, managed_by: super_admin)

    get '/admin/users', headers: html_headers_for(super_admin)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Principal Management')
    expect(response.body).to include('/api/v1/admin/users')
  end

  it 'renders teacher management for admins' do
    admin = create(:user, :admin, theme_preference: :system)
    create(:user, :managed_teacher, managed_by: admin)

    get '/admin/users', headers: html_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Teacher Management')
  end

  it 'rejects students from admin pages' do
    student = create(:user, :student)

    get '/admin/vouchers', headers: html_headers_for(student)

    expect(response).to have_http_status(:forbidden)
  end

  def html_headers_for(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
    {
      'ACCEPT' => 'text/html',
      'Authorization' => "Bearer #{token}"
    }
  end
end