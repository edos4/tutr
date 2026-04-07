RSpec.describe 'Counter caches', type: :model do
  it 'keeps courses.enrollments_count in sync' do
    course = create(:course, :published)

    expect do
      create(:enrollment, course: course)
    end.to change { course.reload.enrollments_count }.by(1)
  end

  it 'keeps lessons.questions_count in sync' do
    lesson = create(:lesson)

    expect do
      create(:question, lesson: lesson)
    end.to change { lesson.reload.questions_count }.by(1)
  end
end