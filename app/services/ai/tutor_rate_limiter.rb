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
      Rails.cache.fetch(self.class.cache_key_for(user: @user, now: @now), expires_in: 1.hour) do
        used = AiTutorLog.for_month(@now).where(user: @user).count
        limit = LIMITS.fetch(Billing::PlanEnforcer.active_plan_for(@user))
        if limit.nil?
          { allowed: true, used: used, limit: 'unlimited', remaining: 'unlimited', resets_at: resets_at.to_date }
        else
          remaining = [limit - used, 0].max
          {
            allowed: used < limit,
            used: used,
            limit: limit,
            remaining: remaining,
            resets_at: resets_at.to_date
          }
        end
      end
    end

    def self.cache_key_for(user:, now: Time.current)
      "tutor-rate-limit:user:#{user.id}:month:#{now.strftime('%Y-%m')}"
    end

    def self.clear_cache!(user:, now: Time.current)
      Rails.cache.delete(cache_key_for(user: user, now: now))
    end

    private

    def resets_at
      @now.next_month.beginning_of_month
    end
  end
end