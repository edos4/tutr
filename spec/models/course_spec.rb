RSpec.describe Course, type: :model do
  subject(:course) { build(:course) }

  it { is_expected.to belong_to(:creator).class_name('User').with_foreign_key(:created_by_id).inverse_of(:courses) }
  it { is_expected.to have_many(:course_modules).order(:position).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_presence_of(:description) }
  it { is_expected.to validate_presence_of(:outcome) }
  it { is_expected.to validate_presence_of(:duration_days) }
  it { is_expected.to validate_numericality_of(:duration_days).only_integer.is_greater_than(0) }
  it { is_expected.to define_enum_for(:target_goal).with_values(build_saas: 0, get_job: 1, earn_income: 2).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:difficulty).with_values(beginner: 0, intermediate: 1, advanced: 2).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:generation_status).with_values(pending: 0, generating: 1, completed: 2, failed: 3).backed_by_column_of_type(:integer) }

  describe '.published' do
    it 'returns only published courses' do
      published_course = create(:course, published: true)
      create(:course, published: false)

      expect(described_class.published).to contain_exactly(published_course)
    end
  end
end