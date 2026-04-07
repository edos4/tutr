RSpec.describe CourseModule, type: :model do
  subject(:course_module) { build(:course_module) }

  it { is_expected.to belong_to(:course).inverse_of(:course_modules) }
  it { is_expected.to have_many(:lessons).order(:position).with_foreign_key(:module_id).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_presence_of(:position) }
  it { is_expected.to validate_numericality_of(:position).only_integer.is_greater_than(0) }

  it 'validates position uniqueness scoped to course_id' do
    existing_module = create(:course_module)
    duplicate_module = build(:course_module, course: existing_module.course, position: existing_module.position)

    expect(duplicate_module).not_to be_valid
    expect(duplicate_module.errors[:position]).to include('has already been taken')
  end

  it 'destroys dependent lessons' do
    course_module = create(:course_module)
    create(:lesson, course_module: course_module)

    expect { course_module.destroy }.to change(Lesson, :count).by(-1)
  end
end