RSpec.describe Enrollment, type: :model do
  subject(:enrollment) { build(:enrollment) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:course) }
  it { is_expected.to validate_presence_of(:enrolled_at) }
  it { is_expected.to define_enum_for(:goal).with_values(build_saas: 0, get_job: 1, earn_income: 2).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:status).with_values(active: 0, paused: 1, completed: 2, dropped: 3).backed_by_column_of_type(:integer) }

  it 'validates uniqueness of user scoped to course' do
    user = create(:user, :student)
    course = create(:course, :published)
    create(:enrollment, user: user, course: course)
    duplicate = build(:enrollment, user: user, course: course)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:user_id]).to include('has already been taken')
  end

  it 'defaults status to active' do
    expect(described_class.new.status).to eq('active')
  end
end