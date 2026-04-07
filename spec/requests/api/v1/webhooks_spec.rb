RSpec.describe 'API V1 Webhooks', type: :request do
  let!(:stripe_setting) { create(:payment_gateway_setting, :active, provider: :stripe, tenant_key: 'default', webhook_secret: 'whsec_test') }
  let!(:paymongo_setting) { create(:payment_gateway_setting, :paymongo, tenant_key: 'default', environment: :test, active: false, webhook_secret: 'whsk_test') }

  it 'accepts a valid stripe webhook' do
    payload = { type: 'invoice.paid', data: { object: { id: 'in_123' } } }.to_json
    event = Stripe::Event.construct_from(JSON.parse(payload))
    allow(Stripe::Webhook).to receive(:construct_event).and_return(event)
    expect(Billing::WebhookProcessor).to receive(:new).with(provider: 'stripe', payload: event, tenant_key: 'default').and_call_original
    allow_any_instance_of(Billing::WebhookProcessor).to receive(:call)

    post '/api/v1/webhooks/stripe', params: payload, headers: { 'CONTENT_TYPE' => 'application/json', 'Stripe-Signature' => 'valid' }

    expect(response).to have_http_status(:ok)
  end

  it 'rejects an invalid stripe signature' do
    allow(Stripe::Webhook).to receive(:construct_event).and_raise(Stripe::SignatureVerificationError.new('invalid', 'sig'))

    post '/api/v1/webhooks/stripe', params: { type: 'invoice.paid' }.to_json, headers: { 'CONTENT_TYPE' => 'application/json', 'Stripe-Signature' => 'invalid' }

    expect(response).to have_http_status(:bad_request)
  end

  it 'accepts a valid paymongo webhook' do
    payload = {
      data: {
        attributes: {
          type: 'payment.paid',
          livemode: false,
          data: { id: 'pay_123', attributes: { metadata: {} } }
        }
      }
    }.to_json
    timestamp = Time.current.to_i.to_s
    signature = OpenSSL::HMAC.hexdigest('SHA256', paymongo_setting.webhook_secret, "#{timestamp}.#{payload}")
    expect(Billing::WebhookProcessor).to receive(:new).with(provider: 'paymongo', payload: kind_of(Hash), tenant_key: 'default').and_call_original
    allow_any_instance_of(Billing::WebhookProcessor).to receive(:call)

    post '/api/v1/webhooks/paymongo', params: payload, headers: {
      'CONTENT_TYPE' => 'application/json',
      'Paymongo-Signature' => "t=#{timestamp},te=#{signature},li="
    }

    expect(response).to have_http_status(:ok)
  end

  it 'rejects a tampered paymongo webhook' do
    payload = {
      data: {
        attributes: {
          type: 'payment.paid',
          livemode: false,
          data: { id: 'pay_123', attributes: { metadata: {} } }
        }
      }
    }.to_json

    post '/api/v1/webhooks/paymongo', params: payload, headers: {
      'CONTENT_TYPE' => 'application/json',
      'Paymongo-Signature' => 't=123,te=bad,li='
    }

    expect(response).to have_http_status(:bad_request)
  end
end