RSpec.describe Admin::CourseAnalytics, type: :service do
  describe '#call' do
    it 'returns course analytics including drop-off and weakness hotspots' do
      course = create(:course, :published)
      course_module = create(:course_module, course: course)
      lesson_one = create(:lesson, course_module: course_module, position: 1, title: 'Setup')
      lesson_two = create(:lesson, course_module: course_module, position: 2, title: 'Deploy')
      question = create(:question, lesson: lesson_one, topic: 'Active Record Associations')
      student_one = create(:user, :student)
      student_two = create(:user, :student)
      create(:enrollment, user: student_one, course: course, status: :active)
      create(:enrollment, user: student_two, course: course, status: :completed)
      create(:lesson_progress, :completed, user: student_one, lesson: lesson_one)
      create(:lesson_progress, user: student_one, lesson: lesson_two, status: :in_progress)
      create(:lesson_progress, :completed, user: student_two, lesson: lesson_one)
      create(:lesson_progress, :completed, user: student_two, lesson: lesson_two)
      create(:student_weakness, user: student_one, topic: question.topic, error_count: 4)
      create(:ai_content, cache_key: "curriculum:course:#{course.id}:v1", content_type: :curriculum)

      result = described_class.new(course: course).call

      expect(result[:enrollment_count]).to eq(2)
      expect(result[:completion_rate]).to eq(50.0)
      expect(result[:lesson_drop_off].first).to include(:lesson_id, :started, :completed, :drop_rate)
      expect(result[:weakness_hotspots]).to include(topic: 'Active Record Associations', total_errors_across_students: 4)
      expect(result[:ai_usage]).to include(curriculum_generations: 1)
    end

    it 'handles a course with zero enrollments' do
      course = create(:course, :published)

      result = described_class.new(course: course).call

      expect(result[:enrollment_count]).to eq(0)
      expect(result[:completion_rate]).to eq(0.0)
    end
  end
end