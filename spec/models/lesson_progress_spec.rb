RSpec.describe LessonProgress, type: :model do
  subject(:lesson_progress) { build(:lesson_progress) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:lesson) }
  it { is_expected.to define_enum_for(:status).with_values(not_started: 0, in_progress: 1, completed: 2, skipped: 3).backed_by_column_of_type(:integer) }

  it 'validates uniqueness of user scoped to lesson' do
    user = create(:user, :student)
    lesson = create(:lesson)
    create(:lesson_progress, user: user, lesson: lesson)
    duplicate = build(:lesson_progress, user: user, lesson: lesson)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:user_id]).to include('has already been taken')
  end

  it 'returns completed progress records' do
    completed = create(:lesson_progress, :completed)
    create(:lesson_progress, status: :in_progress)

    expect(described_class.completed).to contain_exactly(completed)
  end

  it 'returns overdue progress records' do
    overdue = create(:lesson_progress, :overdue)
    create(:lesson_progress, :completed, due_at: 2.days.ago)
    create(:lesson_progress, due_at: 1.day.from_now)

    expect(described_class.overdue).to contain_exactly(overdue)
  end
end