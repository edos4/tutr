RSpec.describe Answer, type: :model do
  subject(:answer) { build(:answer) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:question) }
  it { is_expected.to belong_to(:choice).optional }
  it { is_expected.to validate_presence_of(:answered_at) }

  it 'requires is_correct to be a boolean' do
    answer.is_correct = nil

    expect(answer).not_to be_valid
    expect(answer.errors[:is_correct]).to include('is not included in the list')
  end
end