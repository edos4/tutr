RSpec.describe Question, type: :model do
  subject(:question) { build(:question) }

  it { is_expected.to belong_to(:lesson) }
  it { is_expected.to have_many(:choices).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:body) }
  it { is_expected.to validate_presence_of(:topic) }
  it { is_expected.to define_enum_for(:question_type).with_values(mcq: 0, code_output: 1).backed_by_column_of_type(:integer) }

  it 'is invalid when an mcq has no correct choices' do
    question = build(:question, :without_choices)
    question.choices.build(body: 'Option A', is_correct: false)
    question.choices.build(body: 'Option B', is_correct: false)

    expect(question).not_to be_valid
    expect(question.errors[:choices]).to include('must include exactly one correct choice')
  end

  it 'is invalid when an mcq has multiple correct choices' do
    question = build(:question, :without_choices)
    question.choices.build(body: 'Option A', is_correct: true)
    question.choices.build(body: 'Option B', is_correct: true)

    expect(question).not_to be_valid
    expect(question.errors[:choices]).to include('must include exactly one correct choice')
  end

  it 'is valid when an mcq has exactly one correct choice' do
    question = build(:question, :without_choices)
    question.choices.build(body: 'Option A', is_correct: true)
    question.choices.build(body: 'Option B', is_correct: false)

    expect(question).to be_valid
  end
end