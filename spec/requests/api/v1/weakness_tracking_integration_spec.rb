RSpec.describe 'API V1 Weakness Tracking', type: :request do
  let(:student) { create(:user, :student) }
  let(:teacher) { create(:user, :teacher) }
  let(:course) { create(:course, :published, creator: teacher) }
  let(:course_module) { create(:course_module, course: course) }
  let(:lesson) { create(:lesson, course_module: course_module) }

  it 'tracks wrong answers by topic and enqueues remediation at the threshold' do
    question = build(:question, :without_choices, lesson: lesson, topic: 'Routing Basics', explanation: 'Revisit route helpers.')
    question.choices.build(body: 'Wrong answer', is_correct: false)
    question.choices.build(body: 'Correct answer', is_correct: true)
    question.save!
    wrong_choice = question.choices.find_by!(body: 'Wrong answer')

    expect do
      3.times do
        post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions/#{question.id}/answer",
             params: { choice_id: wrong_choice.id }.to_json,
             headers: auth_headers_for(student)
      end
    end.to have_enqueued_job(Ai::RemediateWeaknessJob).with(student.id, 'Routing Basics').once

    weakness = StudentWeakness.find_by!(user: student, topic: 'Routing Basics')
    expect(weakness.error_count).to eq(3)
    expect(StudentWeakness.critical).to include(weakness)
  end
end