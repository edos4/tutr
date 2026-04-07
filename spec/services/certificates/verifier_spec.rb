RSpec.describe Certificates::Verifier, type: :service do
  it 'returns certificate details for a valid uid' do
    certificate = create(:certificate, :issued)

    result = described_class.new(certificate_uid: certificate.certificate_uid).call

    expect(result.dig(:certificate, :uid)).to eq(certificate.certificate_uid)
  end

  it 'raises not found for an invalid uid' do
    expect do
      described_class.new(certificate_uid: 'missing').call
    end.to raise_error(ActiveRecord::RecordNotFound)
  end
end