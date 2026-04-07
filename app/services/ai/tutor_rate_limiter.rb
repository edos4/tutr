module Ai
  class TutorRateLimiter
    LIMITS = {
      'free' => 10,
      'pro' => 100,
      'enterprise' => nil
    }.freeze

    def initialize(user:, now: Time.current)
      @user = user
      @now = now
    end

    def call
      used = AiTutorLog.for_month(@now).where(user: @user).count
      limit = LIMITS.fetch(@user.plan)
      return { allowed: true, used: used, limit: 'unlimited', remaining: 'unlimited', resets_at: resets_at.to_date } if limit.nil?

      remaining = [limit - used, 0].max
      {
        allowed: used < limit,
        used: used,
        limit: limit,
        remaining: remaining,
        resets_at: resets_at.to_date
      }
    end

    private

    def resets_at
      @now.next_month.beginning_of_month
    end
  end
end