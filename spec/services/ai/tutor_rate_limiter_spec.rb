RSpec.describe Ai::TutorRateLimiter, type: :service do
  describe '#call' do
    it 'allows a free user under the monthly limit' do
      user = create(:user, :student, plan: :free)
      create_list(:ai_tutor_log, 3, user: user, created_at: Time.current)

      result = described_class.new(user: user).call

      expect(result).to include(allowed: true, used: 3, limit: 10, remaining: 7)
    end

    it 'rejects a free user at the limit' do
      user = create(:user, :student, plan: :free)
      create_list(:ai_tutor_log, 10, user: user, created_at: Time.current)

      result = described_class.new(user: user).call

      expect(result).to include(allowed: false, remaining: 0)
    end

    it 'allows a pro user up to 100' do
      user = create(:user, :student, plan: :pro)
      create_list(:ai_tutor_log, 99, user: user, created_at: Time.current)

      result = described_class.new(user: user).call

      expect(result).to include(allowed: true, limit: 100, remaining: 1)
    end

    it 'always allows enterprise users' do
      user = create(:user, :super_admin)

      result = described_class.new(user: user).call

      expect(result).to include(allowed: true, limit: 'unlimited', remaining: 'unlimited')
    end

    it 'uses the active subscription plan when it exceeds the denormalized user plan' do
      user = create(:user, :student, plan: :free)
      create(:subscription, user: user, plan: :pro, status: :active, current_period_end: 2.weeks.from_now)
      create_list(:ai_tutor_log, 50, user: user, created_at: Time.current)

      result = described_class.new(user: user).call

      expect(result).to include(allowed: true, limit: 100, remaining: 50)
    end
  end
end