RSpec.describe Certificates::ProviderClient, type: :service do
  it 'normalizes a successful provider response' do
    stub_request(:post, 'https://certificates.example.test/api/v1/certificates')
      .to_return(status: 200, body: {
        provider: 'mock_certifier',
        provider_certificate_id: 'cert_123',
        verification_url: 'https://certificates.example.test/verify/cert_123',
        metadata: { delivered: true }
      }.to_json, headers: { 'Content-Type' => 'application/json' })

    result = described_class.new.issue_certificate(
      user: build_stubbed(:user),
      course: build_stubbed(:course),
      certificate_uid: SecureRandom.uuid,
      metadata: {}
    )

    expect(result).to include(provider_certificate_id: 'cert_123')
  end

  it 'raises a provider error on timeout' do
    stub_request(:post, 'https://certificates.example.test/api/v1/certificates').to_timeout

    expect do
      described_class.new.issue_certificate(user: build_stubbed(:user), course: build_stubbed(:course), certificate_uid: SecureRandom.uuid, metadata: {})
    end.to raise_error(Certificates::ProviderClient::ProviderError)
  end
end