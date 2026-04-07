RSpec.describe DifficultyAdjustment, type: :model do
  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:lesson) }
end