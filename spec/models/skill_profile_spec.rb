RSpec.describe SkillProfile, type: :model do
  subject(:skill_profile) { create(:skill_profile) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_uniqueness_of(:user_id) }
  it { is_expected.to define_enum_for(:overall_level).with_values(beginner: 0, intermediate: 1, advanced: 2).backed_by_column_of_type(:integer) }

  it 'reads a topic level from the skill data' do
    skill_profile.update!(skill_data: { 'ruby_basics' => { 'score' => 84.0, 'questions_answered' => 8, 'last_updated' => Date.current.iso8601 } })

    expect(skill_profile.level_for('Ruby Basics')).to eq('advanced')
  end

  it 'updates the topic score and overall level' do
    skill_profile.update_skill('Ruby Basics', 25, answered_at: Time.current)

    expect(skill_profile.reload.skill_data['ruby_basics']['questions_answered']).to eq(5)
    expect(skill_profile.score_for('Ruby Basics')).to be > 48
  end
end