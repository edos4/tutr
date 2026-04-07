RSpec.describe Adaptive::SkillAssessor, type: :service do
  let(:user) { create(:user, :student) }
  let(:course) { create(:course, :published) }
  let(:course_module) { create(:course_module, course: course) }
  let(:lesson) { create(:lesson, course_module: course_module) }
  let(:question) { create(:question, lesson: lesson, topic: 'Ruby Basics') }

  it 'updates the skill profile after a correct answer' do
    profile = described_class.new(user: user, question: question, correct: true, answered_at: Time.current).call

    expect(profile.score_for('Ruby Basics')).to be > 50
  end

  it 'updates the score downward after an incorrect answer' do
    profile = described_class.new(user: user, question: question, correct: false, answered_at: Time.current).call

    expect(profile.score_for('Ruby Basics')).to be < 50
  end

  it 'weights recent answers enough to move the score back down' do
    3.times { described_class.new(user: user, question: question, correct: true, answered_at: 2.days.ago).call }
    previous_score = user.skill_profile.reload.score_for('Ruby Basics')

    described_class.new(user: user, question: question, correct: false, answered_at: Time.current).call

    expect(user.skill_profile.reload.score_for('Ruby Basics')).to be < previous_score
  end
end