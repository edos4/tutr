RSpec.describe Accountability::WeeklySummaryJob, type: :job do
  it 'stores a summary ai_content for each course' do
    course = create(:course, :published)
    course_module = create(:course_module, course: course)
    lesson = create(:lesson, course_module: course_module)
    enrollment = create(:enrollment, course: course, status: :active, enrolled_at: 5.days.ago)
    create(:lesson_progress, :completed, user: enrollment.user, lesson: lesson, due_at: 2.days.ago)

    described_class.perform_now

    summary = AiContent.find_by!(cache_key: "summary:course:#{course.id}:week:#{Date.current.cweek}:#{Date.current.year}")
    expect(summary).to have_attributes(content_type: 'summary', model_used: 'accountability-summary')
  end
end