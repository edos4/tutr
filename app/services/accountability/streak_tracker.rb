module Accountability
  class StreakTracker
    def initialize(user:)
      @user = user
    end

    def call(completed_on: Date.current)
      streak = @user.streak || @user.build_streak(current_streak: 0, longest_streak: 0)

      if streak.last_activity_date == completed_on
        streak.save! if streak.new_record?
        return streak
      end

      streak.current_streak = if streak.last_activity_date == completed_on - 1
                                streak.current_streak + 1
                              else
                                1
                              end
      streak.longest_streak = [streak.longest_streak, streak.current_streak].max
      streak.last_activity_date = completed_on
      streak.save!
      streak
    end
  end
end