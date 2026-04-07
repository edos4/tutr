RSpec.describe CodingQuestion, type: :model do
  subject(:coding_question) { build(:coding_question) }

  it { is_expected.to belong_to(:lesson) }
  it { is_expected.to validate_presence_of(:prompt) }
  it { is_expected.to validate_presence_of(:expected_output) }

  it 'defines validation_type as the expected enum mapping' do
    expect(described_class.validation_types).to eq('exact_match' => 0, 'regex' => 1, 'includes' => 2)
  end
end