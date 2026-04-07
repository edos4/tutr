RSpec.describe Choice, type: :model do
  subject(:choice) { build(:choice) }

  it { is_expected.to belong_to(:question) }
  it { is_expected.to validate_presence_of(:body) }
end