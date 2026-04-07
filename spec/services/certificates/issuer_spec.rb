RSpec.describe Certificates::Issuer, type: :service do
  let(:user) { create(:user, :student) }
  let(:course) { create(:course, :published) }
  let(:course_module) { create(:course_module, course: course) }
  let!(:lesson) { create(:lesson, course_module: course_module) }
  let!(:question) { create(:question, lesson: lesson) }
  let(:provider_client) { instance_double(Certificates::ProviderClient) }

  before do
    create(:enrollment, :paid, user: user, course: course)
  end

  it 'issues a certificate when the course is complete' do
    create(:lesson_progress, user: user, lesson: lesson, status: :completed, completed_at: Time.current)
    create(:answer, :correct, user: user, question: question)
    allow(provider_client).to receive(:issue_certificate).and_return(
      provider: 'mock_certifier',
      provider_certificate_id: 'cert_123',
      verification_url: 'https://certificates.example.test/verify/cert_123',
      metadata: { delivered: true }
    )

    certificate = described_class.new(user: user, course: course, provider_client: provider_client).call

    expect(certificate).to be_issued
    expect(certificate.provider_certificate_id).to eq('cert_123')
  end

  it 'rejects issuance for an incomplete course' do
    expect do
      described_class.new(user: user, course: course, provider_client: provider_client).prepare!
    end.to raise_error(Certificates::Issuer::IssuanceError, /100% complete/)
  end

  it 'marks the certificate failed on provider error' do
    create(:lesson_progress, user: user, lesson: lesson, status: :completed, completed_at: Time.current)
    create(:answer, :correct, user: user, question: question)
    allow(provider_client).to receive(:issue_certificate).and_raise(Certificates::ProviderClient::ProviderError, 'timeout')

    expect do
      described_class.new(user: user, course: course, provider_client: provider_client).call
    end.to raise_error(Certificates::Issuer::IssuanceError, 'timeout')

    expect(Certificate.find_by!(user: user, course: course)).to be_failed
  end
end