RSpec.describe Admin::CoursePublisher do
  let(:admin) { create(:user, :admin) }
  let(:course) { create(:course, published: false) }

  describe '#call' do
    it 'raises when the draft has no syllabus' do
      expect do
        described_class.new(course: course, actor: admin).call
      end.to raise_error(Admin::CoursePublisher::ValidationError, 'Generate a syllabus draft before publishing.')
    end

    it 'publishes and normalizes module, lesson, and question positions' do
      course_module = course.course_modules.create!(title: 'Module One', description: 'Description', position: 3)
      lesson = course_module.lessons.create!(title: 'Lesson One', body: 'Body', position: 4, is_preview: false, due_offset_days: 2)
      question = lesson.questions.build(body: 'Question body?', topic: 'Topic', explanation: 'Explanation', question_type: :mcq, position: 7)
      question.choices.build(body: 'Correct', is_correct: true)
      question.choices.build(body: 'Incorrect', is_correct: false)
      question.save!

      described_class.new(course: course, actor: admin).call

      expect(course.reload).to be_published
      expect(course_module.reload.position).to eq(1)
      expect(lesson.reload.position).to eq(1)
      expect(lesson.reload.is_preview).to be(true)
      expect(question.reload.position).to eq(1)
    end
  end
end