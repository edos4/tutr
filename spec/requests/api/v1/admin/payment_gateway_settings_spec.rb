RSpec.describe 'API V1 Admin Payment Gateway Settings', type: :request do
  it 'allows super admins to list payment gateway settings' do
    super_admin = create(:user, :super_admin)
    create(:payment_gateway_setting, :active, tenant_key: 'default')

    get '/api/v1/admin/payment_gateway_settings', headers: auth_headers_for(super_admin)

    expect(response).to have_http_status(:ok)
    expect(parsed_body.fetch('payment_gateway_settings')).not_to be_empty
  end

  it 'allows super admins to create a payment gateway setting' do
    super_admin = create(:user, :super_admin)

    post '/api/v1/admin/payment_gateway_settings', params: {
      tenant_key: 'acme',
      provider: 'paymongo',
      environment: 'test',
      public_key: 'pk_test_paymongo',
      secret_key: 'sk_test_paymongo',
      webhook_secret: 'whsk_test_paymongo',
      metadata: { region: 'ph' }
    }.to_json, headers: auth_headers_for(super_admin)

    expect(response).to have_http_status(:created)
    expect(parsed_body.dig('payment_gateway_setting', 'provider')).to eq('paymongo')
  end

  it 'allows a super admin to activate a gateway setting' do
    super_admin = create(:user, :super_admin)
    active_setting = create(:payment_gateway_setting, :active, tenant_key: 'acme', environment: :test)
    inactive_setting = create(:payment_gateway_setting, :paymongo, tenant_key: 'acme', environment: :test, active: false)

    patch "/api/v1/admin/payment_gateway_settings/#{inactive_setting.id}/activate", headers: auth_headers_for(super_admin)

    expect(response).to have_http_status(:ok)
    expect(active_setting.reload.active).to be(false)
    expect(inactive_setting.reload.active).to be(true)
  end

  it 'rejects admins who are not super admins' do
    admin = create(:user, :admin)

    get '/api/v1/admin/payment_gateway_settings', headers: auth_headers_for(admin)

    expect(response).to have_http_status(:forbidden)
  end

  def parsed_body
    JSON.parse(response.body)
  end
end