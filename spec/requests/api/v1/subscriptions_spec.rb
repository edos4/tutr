RSpec.describe 'API V1 Subscriptions', type: :request do
  let(:student) { create(:user, :student) }
  let(:manager) { instance_double(Billing::SubscriptionManager) }

  before do
    allow(Billing::SubscriptionManager).to receive(:new).and_return(manager)
  end

  it 'creates a subscription' do
    subscription = build_stubbed(:subscription, user: student, plan: :pro)
    allow(manager).to receive(:create!).and_return(subscription)

    post '/api/v1/subscriptions', params: { plan: 'pro', payment_method_token: 'pm_123' }.to_json, headers: auth_headers_for(student)

    expect(response).to have_http_status(:created)
    expect(parsed_body.dig('subscription', 'plan')).to eq('pro')
  end

  it 'updates a subscription' do
    subscription = create(:subscription, user: student, plan: :pro)
    updated = build_stubbed(:subscription, id: subscription.id, user: student, plan: :enterprise)
    allow(manager).to receive(:update!).and_return(updated)

    patch "/api/v1/subscriptions/#{subscription.id}", params: { plan: 'enterprise' }.to_json, headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.dig('subscription', 'plan')).to eq('enterprise')
  end

  it 'cancels a subscription' do
    subscription = create(:subscription, user: student, plan: :pro)
    canceled = build_stubbed(:subscription, id: subscription.id, user: student, status: :canceled, canceled_at: Time.current)
    allow(manager).to receive(:cancel!).and_return(canceled)

    delete "/api/v1/subscriptions/#{subscription.id}", headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.dig('subscription', 'status')).to eq('canceled')
  end

  def parsed_body
    JSON.parse(response.body)
  end
end