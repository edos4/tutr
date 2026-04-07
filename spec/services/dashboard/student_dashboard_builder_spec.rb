RSpec.describe Dashboard::StudentDashboardBuilder, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }

    it 'returns the full dashboard hash for a populated student' do
      course = create(:course, :published, outcome: 'Ship a Rails app')
      course_module = create(:course_module, course: course)
      lesson = create(:lesson, course_module: course_module, title: 'Intro')
      create(:enrollment, :paid, user: student, course: course)
      create(:lesson_progress, :completed, user: student, lesson: lesson, completed_at: 1.day.ago)
      create(:student_weakness, :critical, user: student, topic: 'Ruby Enumerables')
      create(:ai_content,
             cache_key: Ai::RemediationEngine.cache_key_for(user_id: student.id, topic: 'Ruby Enumerables', error_count: 3),
             content_type: :remediation,
             body: '{"explanation":"Use map for transformation."}')
      create(:streak, user: student, current_streak: 3, longest_streak: 5, last_activity_date: Date.current)

      result = described_class.new(user: student).call

      expect(result.keys).to contain_exactly(:user, :enrollments, :weaknesses, :recent_activity)
      expect(result[:enrollments].first).to include(:progress_percentage, :behind_schedule, :overdue_lessons, :next_lesson)
      expect(result[:weaknesses].first).to include(topic: 'Ruby Enumerables', remediation_available: true)
    end

    it 'handles a student with no enrollments' do
      result = described_class.new(user: student).call

      expect(result[:enrollments]).to eq([])
      expect(result[:weaknesses]).to eq([])
      expect(result[:recent_activity]).to eq([])
    end
  end
end