module Admin
  class PlatformAnalytics
    CACHE_TTL = 30.minutes

    def call
      Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
        {
          total_users: User.count,
          active_enrollments: Enrollment.active_only.count,
          completion_rate: completion_rate,
          ai_tokens_used_this_month: ai_tokens_used_this_month,
          ai_credits_consumed: User.sum(:ai_credits_used)
        }
      end
    end

    private

    def completion_rate
      total = Enrollment.count
      return 0.0 if total.zero?

      ((Enrollment.where(status: :completed).count.to_f / total) * 100).round(1)
    end

    def ai_tokens_used_this_month
      total = AiContent.where(generated_at: Time.current.beginning_of_month..Time.current.end_of_month).sum(:tokens_used)
      return total unless defined?(AiTutorLog)
      return total unless AiTutorLog.table_exists?

      total + AiTutorLog.where(created_at: Time.current.beginning_of_month..Time.current.end_of_month).sum(:tokens_used)
    end

    def cache_key
      month_key = Time.current.strftime('%Y-%m')
      "analytics:platform:#{month_key}"
    end
  end
end