RSpec.describe Certificates::IssueCertificateJob, type: :job do
  it 'updates a certificate to issued on success' do
    certificate = create(:certificate)
    issuer = instance_double(Certificates::Issuer)
    allow(Certificates::Issuer).to receive(:new).and_return(issuer)
    allow(issuer).to receive(:call) do
      certificate.update!(status: :issued, issued_at: Time.current)
    end

    described_class.perform_now(certificate.id)

    expect(certificate.reload).to be_issued
  end

  it 'raises when issuance fails' do
    certificate = create(:certificate)
    allow(Certificates::Issuer).to receive(:new).and_raise(Certificates::Issuer::IssuanceError, 'failed')

    expect do
      described_class.perform_now(certificate.id)
    end.to raise_error(Certificates::Issuer::IssuanceError)
  end
end