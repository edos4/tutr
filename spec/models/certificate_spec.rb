RSpec.describe Certificate, type: :model do
  subject(:certificate) { build(:certificate) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:course) }
  it { is_expected.to validate_presence_of(:provider) }
  it { is_expected.to validate_uniqueness_of(:user_id).scoped_to(:course_id) }
  it { is_expected.to define_enum_for(:status).with_values(pending: 0, issued: 1, failed: 2).backed_by_column_of_type(:integer) }

  it 'generates a certificate uid on create' do
    certificate.save!

    expect(certificate.certificate_uid).to match(/\A[0-9a-f\-]{36}\z/)
  end
end