RSpec.describe 'Certificates Page', type: :request do
  let(:student) { create(:user, :student, theme_preference: :system) }

  it 'renders the student certificates interface with issuance controls' do
    course = create(:course, :published)
    create(:enrollment, :paid, user: student, course: course)
    create(:certificate, :issued, user: student, course: course, verification_url: 'https://certificates.example.test/verify/cert_1')

    get '/certificates', headers: html_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Certificates')
    expect(response.body).to include('issue-certificate')
    expect(response.body).to include('/api/v1/courses/')
    expect(response.body).to include('Open Verification')
  end

  it 'requires authentication' do
    get '/certificates'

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