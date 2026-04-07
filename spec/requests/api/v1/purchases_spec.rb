RSpec.describe 'API V1 Purchases', type: :request do
  let(:student) { create(:user, :student) }
  let(:course) { create(:course, :published) }
  let(:purchaser) { instance_double(Billing::CoursePurchaser) }

  before do
    allow(Billing::CoursePurchaser).to receive(:new).and_return(purchaser)
  end

  it 'creates a course purchase' do
    purchase = build_stubbed(:course_purchase, user: student, course: course, amount_cents: 7_500)
    allow(purchaser).to receive(:call).and_return(purchase)

    post "/api/v1/courses/#{course.id}/purchase", params: { amount_cents: 7_500, currency: 'usd', payment_method_token: 'pm_123' }.to_json, headers: auth_headers_for(student)

    expect(response).to have_http_status(:created)
    expect(parsed_body.dig('purchase', 'amount_cents')).to eq(7_500)
  end

  it 'returns unprocessable when the purchase fails' do
    allow(purchaser).to receive(:call).and_raise(Billing::ProviderClient::BillingError, 'Course has already been purchased')

    post "/api/v1/courses/#{course.id}/purchase", params: { amount_cents: 7_500 }.to_json, headers: auth_headers_for(student)

    expect(response).to have_http_status(:unprocessable_content)
    expect(parsed_body).to eq('error' => 'Course has already been purchased')
  end

  def parsed_body
    JSON.parse(response.body)
  end
end