RSpec.describe Adaptive::RecalculateSkillsJob, type: :job do
  it 'recalculates the skill profile from answer history' do
    user = create(:user, :student)
    course = create(:course, :published)
    course_module = create(:course_module, course: course)
    lesson = create(:lesson, course_module: course_module)
    question = create(:question, lesson: lesson, topic: 'Testing')
    create(:answer, :correct, user: user, question: question, answered_at: 1.day.ago)
    create(:answer, :incorrect, user: user, question: question, answered_at: Time.current)

    described_class.perform_now(user.id)

    expect(user.reload.skill_profile).to be_present
    expect(user.skill_profile.skill_data['testing']['questions_answered']).to eq(2)
  end
end