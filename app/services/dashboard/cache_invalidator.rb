module Dashboard
  class CacheInvalidator
    def self.invalidate!(user)
      return if user.nil?

      Rails.cache.delete(StudentDashboardBuilder.cache_key_for(user))
    end
  end
end