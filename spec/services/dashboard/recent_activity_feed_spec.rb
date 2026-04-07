RSpec.describe Dashboard::RecentActivityFeed, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }
    let(:lesson) { create(:lesson) }
    let(:question) { create(:question, lesson: lesson) }

    it 'merges lesson completions and answer submissions sorted most recent first' do
      create(:lesson_progress, :completed, user: student, lesson: lesson, completed_at: 1.hour.ago)
      create(:answer, :incorrect, user: student, question: question, answered_at: 10.minutes.ago)

      feed = described_class.new(user: student).call

      expect(feed.map { |item| item[:type] }).to eq(%w[question_answered lesson_completed])
    end

    it 'returns empty array when no activity exists' do
      expect(described_class.new(user: student).call).to eq([])
    end
  end
end