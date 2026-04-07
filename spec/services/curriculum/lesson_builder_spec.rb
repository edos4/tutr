RSpec.describe Curriculum::LessonBuilder, type: :service do
  describe '#call' do
    it 'auto-assigns position as max plus one' do
      course_module = create(:course_module)
      create(:lesson, course_module: course_module, position: 1)

      lesson = described_class.new(
        course_module: course_module,
        params: { title: 'Second lesson', body: 'Keep going.', due_offset_days: 2 }
      ).call

      expect(lesson.position).to eq(2)
    end

    it 'assigns position one for the first lesson in a module' do
      course_module = create(:course_module)

      lesson = described_class.new(
        course_module: course_module,
        params: { title: 'First lesson', body: 'Start here.', due_offset_days: 1 }
      ).call

      expect(lesson.position).to eq(1)
    end
  end
end