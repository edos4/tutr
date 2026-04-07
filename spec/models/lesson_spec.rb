RSpec.describe Lesson, type: :model do
  subject(:lesson) { build(:lesson) }

  it { is_expected.to belong_to(:course_module).class_name('CourseModule').with_foreign_key(:module_id).inverse_of(:lessons) }
  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_presence_of(:position) }
  it { is_expected.to validate_numericality_of(:position).only_integer.is_greater_than(0) }

  it 'validates position uniqueness scoped to module_id' do
    existing_lesson = create(:lesson)
    duplicate_lesson = build(:lesson, course_module: existing_lesson.course_module, position: existing_lesson.position)

    expect(duplicate_lesson).not_to be_valid
    expect(duplicate_lesson.errors[:position]).to include('has already been taken')
  end

  describe '.previews' do
    it 'returns only preview lessons' do
      preview_lesson = create(:lesson, :preview)
      create(:lesson, is_preview: false)

      expect(described_class.previews).to contain_exactly(preview_lesson)
    end
  end
end