RSpec.describe Progress::WeaknessAggregator, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }
    let(:course) { create(:course, :published) }
    let(:course_module) { create(:course_module, course: course) }
    let!(:lesson) { create(:lesson, course_module: course_module) }
    let!(:question) { create(:question, lesson: lesson, topic: 'Active Record Associations') }

    it 'returns weaknesses ranked by error_count descending' do
      high = create(:student_weakness, user: student, topic: 'Active Record Associations', error_count: 5, last_triggered_at: 2.hours.ago)
      low = create(:student_weakness, user: student, topic: 'Routing Basics', error_count: 2, last_triggered_at: 1.hour.ago)

      result = described_class.new(user: student).call

      expect(result).to eq([high, low])
    end

    it 'filters by course when course_id is provided' do
      matching = create(:student_weakness, user: student, topic: 'Active Record Associations', error_count: 3)
      create(:student_weakness, user: student, topic: 'Routing Basics', error_count: 2)

      result = described_class.new(user: student, course_id: course.id).call

      expect(result).to contain_exactly(matching)
    end

    it 'returns an empty array when the user has no weaknesses' do
      result = described_class.new(user: student).call

      expect(result).to be_empty
    end
  end
end