RSpec.describe 'API V1 Answers', type: :request do
  let(:student) { create(:user, :student) }
  let(:teacher) { create(:user, :teacher) }
  let(:course) { create(:course, :published, creator: teacher) }
  let(:course_module) { create(:course_module, course: course) }
  let(:lesson) { create(:lesson, course_module: course_module) }

  it 'returns correct true for the right mcq choice' do
    question = build(:question, :without_choices, lesson: lesson, explanation: 'Correct because the association direction is right.')
    question.choices.build(body: 'Wrong answer', is_correct: false)
    question.choices.build(body: 'Correct answer', is_correct: true)
    question.save!
    wrong_choice = question.choices.find_by!(body: 'Wrong answer')
    correct_choice = question.choices.find_by!(body: 'Correct answer')

        expect do
       post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions/#{question.id}/answer",
         params: { choice_id: correct_choice.id }.to_json,
         headers: auth_headers_for(student)
        end.to change(Answer, :count).by(1)

    expect(response).to have_http_status(:ok)
    expect(parsed_body).to eq('correct' => true, 'explanation' => 'Correct because the association direction is right.')
    expect(wrong_choice.reload.is_correct).to be(false)
        expect(student.lesson_progresses.find_by!(lesson: lesson)).to be_completed
        expect(student.answers.order(:id).last.choice_id).to eq(correct_choice.id)
  end

  it 'returns correct false for the wrong mcq choice' do
    question = build(:question, :without_choices, lesson: lesson, explanation: 'Look at the core concept again.')
    question.choices.build(body: 'Wrong answer', is_correct: false)
    question.choices.build(body: 'Correct answer', is_correct: true)
    question.save!
    wrong_choice = question.choices.find_by!(body: 'Wrong answer')

    post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions/#{question.id}/answer",
         params: { choice_id: wrong_choice.id }.to_json,
         headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body).to eq('correct' => false, 'explanation' => 'Look at the core concept again.')
        expect(student.lesson_progresses.find_by!(lesson: lesson).status).to eq('in_progress')
  end

  it 'evaluates a code output answer' do
    question = create(:question, :code_output, lesson: lesson, explanation: 'Match the exact printed output.')
    create(:coding_question, lesson: lesson, expected_output: '4', validation_type: :exact_match)

    post "/api/v1/courses/#{course.id}/modules/#{course_module.id}/lessons/#{lesson.id}/questions/#{question.id}/answer",
         params: { answer_text: '4' }.to_json,
         headers: auth_headers_for(student)

    expect(response).to have_http_status(:ok)
    expect(parsed_body).to eq('correct' => true, 'explanation' => 'Match the exact printed output.')
        expect(student.answers.order(:id).last.answer_text).to eq('4')
        expect(student.lesson_progresses.find_by!(lesson: lesson)).to be_completed
  end

  def parsed_body
    JSON.parse(response.body)
  end
end