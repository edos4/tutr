RSpec.describe Accountability::StreakTracker, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }

    it 'increments current_streak when last activity was yesterday' do
      create(:streak, user: student, current_streak: 2, longest_streak: 2, last_activity_date: Date.current - 1)

      streak = described_class.new(user: student).call

      expect(streak.current_streak).to eq(3)
      expect(streak.longest_streak).to eq(3)
    end

    it 'resets current_streak to 1 when the gap is greater than one day' do
      create(:streak, user: student, current_streak: 5, longest_streak: 7, last_activity_date: Date.current - 3)

      streak = described_class.new(user: student).call

      expect(streak.current_streak).to eq(1)
      expect(streak.longest_streak).to eq(7)
    end

    it 'does nothing when last activity was today' do
      create(:streak, user: student, current_streak: 4, longest_streak: 6, last_activity_date: Date.current)

      streak = described_class.new(user: student).call

      expect(streak.current_streak).to eq(4)
      expect(streak.longest_streak).to eq(6)
    end

    it 'creates a streak record if none exists' do
      streak = described_class.new(user: student).call

      expect(streak).to be_persisted
      expect(streak.current_streak).to eq(1)
      expect(streak.longest_streak).to eq(1)
    end
  end
end