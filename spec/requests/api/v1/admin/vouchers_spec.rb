RSpec.describe 'API V1 Admin Vouchers', type: :request do
  it 'allows an admin to create a voucher' do
    admin = create(:user, :admin)
    course = create(:course, :published)

    post '/api/v1/admin/vouchers', params: {
      voucher: {
        course_id: course.id,
        code: 'SCHOOL-100',
        max_redemptions: 30
      }
    }.to_json, headers: auth_headers_for(admin)

    expect(response).to have_http_status(:created)
    expect(JSON.parse(response.body).dig('voucher', 'code')).to eq('SCHOOL-100')
  end

  it 'lists vouchers' do
    admin = create(:user, :admin)
    voucher = create(:voucher, created_by: admin)

    get '/api/v1/admin/vouchers', headers: auth_headers_for(admin)

    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body).fetch('vouchers').map { |item| item['id'] }).to include(voucher.id)
  end
end