RSpec.describe Progress::LessonCompleter, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }
    let(:lesson) { create(:lesson) }

    it 'marks the lesson as completed and timestamps it' do
      progress = create(:lesson_progress, user: student, lesson: lesson, status: :in_progress, started_at: 1.hour.ago, completed_at: nil)

      result = described_class.new(user: student, lesson: lesson).call

      expect(result).to eq(progress.reload)
      expect(result.status).to eq('completed')
      expect(result.completed_at).to be_present
    end

    it 'does not re-complete an already completed lesson' do
      progress = create(:lesson_progress, :completed, user: student, lesson: lesson)

      expect do
        described_class.new(user: student, lesson: lesson).call
      end.not_to change { progress.reload.completed_at }
    end

    it 'returns the updated progress record' do
      create(:lesson_progress, user: student, lesson: lesson, status: :not_started)

      result = described_class.new(user: student, lesson: lesson).call

      expect(result).to be_a(LessonProgress)
      expect(result).to be_completed
    end
  end
end