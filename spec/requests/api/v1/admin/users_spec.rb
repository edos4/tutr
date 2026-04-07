RSpec.describe 'API V1 Admin Users', type: :request do
  it 'allows a super admin to create an admin' do
    super_admin = create(:user, :super_admin)

    post '/api/v1/admin/users', params: {
      user: {
        email: 'principal1@school.test',
        password: 'Password123!',
        password_confirmation: 'Password123!',
        role: 'admin'
      }
    }.to_json, headers: auth_headers_for(super_admin)

    expect(response).to have_http_status(:created)
    expect(JSON.parse(response.body).dig('user', 'role')).to eq('admin')
  end

  it 'allows an admin to create a teacher' do
    admin = create(:user, :admin)

    post '/api/v1/admin/users', params: {
      user: {
        email: 'teacher1@school.test',
        password: 'Password123!',
        password_confirmation: 'Password123!',
        role: 'teacher'
      }
    }.to_json, headers: auth_headers_for(admin)

    expect(response).to have_http_status(:created)
    expect(JSON.parse(response.body).dig('user', 'managed_by_id')).to eq(admin.id)
  end

  it 'returns managed teachers for an admin' do
    admin = create(:user, :admin)
    teacher = create(:user, :managed_teacher, managed_by: admin)

    get '/api/v1/admin/users?role=teacher', headers: auth_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body).fetch('users').map { |user| user['id'] }).to contain_exactly(teacher.id)
  end
end