RSpec.describe Admin::PlatformAnalytics, type: :service do
  describe '#call' do
    it 'returns platform-wide counts and token usage' do
      create(:user, :student)
      create(:enrollment, status: :active)
      create(:enrollment, status: :completed)
      create(:ai_content, generated_at: Time.current, tokens_used: 120)

      result = described_class.new.call

      expect(result[:total_users]).to be >= 3
      expect(result[:active_enrollments]).to eq(1)
      expect(result[:completion_rate]).to eq(50.0)
      expect(result[:ai_tokens_used_this_month]).to be >= 120
    end
  end
end