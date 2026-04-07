RSpec.describe Progress::WeaknessTracker, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }
    let(:lesson) { create(:lesson) }
    let(:question) { create(:question, lesson: lesson, topic: 'Routing Basics') }

    it 'creates a weakness record for the first wrong answer on a topic' do
      weakness = described_class.new(user: student, question: question).call

      expect(weakness).to be_persisted
      expect(weakness.error_count).to eq(1)
      expect(weakness.topic).to eq('Routing Basics')
    end

    it 'increments error_count on subsequent wrong answers' do
      create(:student_weakness, user: student, topic: 'Routing Basics', error_count: 2)

      weakness = described_class.new(user: student, question: question).call

      expect(weakness.error_count).to eq(3)
    end

    it 'updates last_triggered_at' do
      weakness = create(:student_weakness, user: student, topic: 'Routing Basics', last_triggered_at: 2.days.ago)
      previous_triggered_at = weakness.last_triggered_at

      result = described_class.new(user: student, question: question).call

      expect(result.last_triggered_at).to be > previous_triggered_at
    end

    it 'does not create duplicate records for the same user and topic' do
      create(:student_weakness, user: student, topic: 'Routing Basics', error_count: 1)

      expect do
        described_class.new(user: student, question: question).call
      end.not_to change(StudentWeakness, :count)
    end
  end
end