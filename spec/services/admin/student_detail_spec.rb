RSpec.describe Admin::StudentDetail, type: :service do
  describe '#call' do
    it 'returns a full student profile without exposing other students data' do
      student = create(:user, :student)
      other_student = create(:user, :student)
      course = create(:course, :published)
      course_module = create(:course_module, course: course)
      lesson = create(:lesson, course_module: course_module)
      question = create(:question, lesson: lesson, topic: 'Routing Basics')
      create(:enrollment, user: student, course: course)
      create(:lesson_progress, :overdue, user: student, lesson: lesson)
      create(:student_weakness, user: student, topic: 'Routing Basics', error_count: 3)
      create(:answer, :incorrect, user: student, question: question)
      create(:answer, :correct, user: other_student, question: question)

      result = described_class.new(student: student).call

      expect(result.dig(:student, :id)).to eq(student.id)
      expect(result[:weaknesses].map { |weakness| weakness[:topic] }).to eq(['Routing Basics'])
      expect(result[:answer_history].all? { |answer| answer[:topic] == 'Routing Basics' }).to be(true)
    end
  end
end