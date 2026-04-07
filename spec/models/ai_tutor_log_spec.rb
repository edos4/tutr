RSpec.describe AiTutorLog, type: :model do
  subject(:ai_tutor_log) { build(:ai_tutor_log) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:lesson).optional }
  it { is_expected.to validate_presence_of(:prompt) }
  it { is_expected.to define_enum_for(:status).with_values(pending: 0, completed: 1, failed: 2).backed_by_column_of_type(:integer) }

  it 'returns pending tutor logs' do
    pending_log = create(:ai_tutor_log, status: :pending)
    create(:ai_tutor_log, :completed)

    expect(described_class.pending).to contain_exactly(pending_log)
  end

  it 'returns current month logs in for_month scope' do
    current_month = create(:ai_tutor_log, created_at: Time.current)
    create(:ai_tutor_log, created_at: 2.months.ago)

    expect(described_class.for_month).to contain_exactly(current_month)
  end
end