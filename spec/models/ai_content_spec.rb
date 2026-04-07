RSpec.describe AiContent, type: :model do
  subject(:ai_content) { build(:ai_content) }

  it { is_expected.to validate_presence_of(:cache_key) }
  it { is_expected.to validate_presence_of(:body) }
  it { is_expected.to define_enum_for(:content_type).with_values(curriculum: 0, remediation: 1, tutor_response: 2, explanation: 3, summary: 4).backed_by_column_of_type(:integer) }

  it 'validates cache key uniqueness' do
    create(:ai_content, cache_key: ai_content.cache_key)

    expect(ai_content).not_to be_valid
    expect(ai_content.errors[:cache_key]).to include('has already been taken')
  end
end