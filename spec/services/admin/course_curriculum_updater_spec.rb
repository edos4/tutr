RSpec.describe Admin::CourseCurriculumUpdater do
  describe '#call' do
    it 'updates nested curriculum when singular nested hashes are submitted' do
      course = create(:course)
      course_module = course.course_modules.create!(title: 'Module One', description: 'Old module', position: 1)
      lesson = course_module.lessons.create!(title: 'Lesson One', body: 'Old lesson body', position: 1, is_preview: true, due_offset_days: 1)
      question = lesson.questions.build(body: 'Old question?', topic: 'Old topic', explanation: 'Old explanation', question_type: :mcq, position: 1)
      question.choices.build(body: 'Old correct', is_correct: true)
      question.choices.build(body: 'Old incorrect', is_correct: false)
      question.save!

      correct_choice = question.choices.find_by!(is_correct: true)
      incorrect_choice = question.choices.find_by!(is_correct: false)

      params = ActionController::Parameters.new(
        modules_attributes: {
          id: course_module.id,
          title: 'Updated Module One',
          description: 'Updated module',
          lessons_attributes: {
            id: lesson.id,
            title: 'Updated Lesson One',
            body: 'Updated lesson body',
            due_offset_days: 3,
            questions_attributes: {
              id: question.id,
              body: 'Updated question?',
              topic: 'Ruby APIs',
              explanation: 'Updated explanation',
              question_type: 'mcq',
              choices_attributes: {
                '0' => { id: correct_choice.id, body: 'Updated correct', is_correct: '1' },
                '1' => { id: incorrect_choice.id, body: 'Updated incorrect', is_correct: '0' }
              }
            }
          }
        }
      ).permit!

      described_class.new(course: course, params: params).call

      expect(course_module.reload.title).to eq('Updated Module One')
      expect(lesson.reload.title).to eq('Updated Lesson One')
      expect(lesson.due_offset_days).to eq(3)
      expect(question.reload.body).to eq('Updated question?')
      expect(correct_choice.reload.body).to eq('Updated correct')
      expect(correct_choice.is_correct).to be(true)
      expect(incorrect_choice.reload.body).to eq('Updated incorrect')
      expect(incorrect_choice.is_correct).to be(false)
    end
  end
end