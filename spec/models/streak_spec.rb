RSpec.describe Streak, type: :model do
  subject(:streak) { build(:streak) }

  it { is_expected.to belong_to(:user) }

  it 'validates uniqueness of user_id' do
    user = create(:user, :student)
    create(:streak, user: user)
    duplicate = build(:streak, user: user)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:user_id]).to include('has already been taken')
  end

  it 'defaults current_streak to 0' do
    expect(described_class.new.current_streak).to eq(0)
  end

  it 'defaults longest_streak to 0' do
    expect(described_class.new.longest_streak).to eq(0)
  end
end