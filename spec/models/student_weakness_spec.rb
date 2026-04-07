RSpec.describe StudentWeakness, type: :model do
  subject(:student_weakness) { build(:student_weakness) }

  it { is_expected.to belong_to(:user) }

  it 'validates topic uniqueness scoped to user' do
    user = create(:user, :student)
    create(:student_weakness, user: user, topic: 'Routing Basics')
    duplicate = build(:student_weakness, user: user, topic: 'Routing Basics')

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:topic]).to include('has already been taken')
  end

  it 'returns only critical weaknesses' do
    critical = create(:student_weakness, :critical)
    create(:student_weakness, error_count: 2)

    expect(described_class.critical).to contain_exactly(critical)
  end

  it 'orders weaknesses by most recent first' do
    recent = create(:student_weakness, last_triggered_at: 1.hour.ago)
    older = create(:student_weakness, topic: 'Ruby Enumerables', last_triggered_at: 2.days.ago)

    expect(described_class.recent.to_a.first(2)).to eq([recent, older])
  end
end