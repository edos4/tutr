RSpec.describe 'Website', type: :request do
  it 'renders the website with marketing sections, auth forms, and theme toggle' do
    create_list(:course, 2, :published)

    get '/'

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Tutr Website')
    expect(response.body).to include('Create Student Account')
    expect(response.body).to include('How It Works')
    expect(response.body).to include('theme-toggle')
  end

  it 'updates website theme and redirects back to the landing page' do
    patch '/dashboard/theme', params: { theme: 'light', return_to: '/' }

    expect(response).to redirect_to('/')
    expect(response.cookies['dashboard_theme']).to eq('light')
  end

  it 'registers from the website and reaches the student dashboard' do
    post '/register', params: {
      user: {
        email: 'website.student@example.com',
        password: 'Password123!',
        password_confirmation: 'Password123!'
      }
    }

    expect(response).to redirect_to('/dashboard')

    follow_redirect!

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Student Dashboard')
  end

  it 'logs in from the website and redirects admins to the admin dashboard' do
    admin = create(:user, :admin, email: 'website.admin@example.com', password: 'Password123!', password_confirmation: 'Password123!')

    post '/login', params: {
      user: {
        email: admin.email,
        password: 'Password123!'
      }
    }

    expect(response).to redirect_to('/admin/dashboard')

    follow_redirect!

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Admin Dashboard')
  end

  it 'logs out from the website and returns to the root page' do
    student = create(:user, :student, email: 'website.logout@example.com', password: 'Password123!', password_confirmation: 'Password123!')
    post '/login', params: {
      user: {
        email: student.email,
        password: 'Password123!'
      }
    }

    delete '/logout'

    expect(response).to redirect_to('/')

    follow_redirect!

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Tutr Website')
  end
end