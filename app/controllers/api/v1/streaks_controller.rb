module Api
  module V1
    class StreaksController < ApplicationController
      before_action :authenticate_user!

      def show
        streak = current_user.streak || Streak.new(current_streak: 0, longest_streak: 0)

        render json: {
          streak: {
            current_streak: streak.current_streak,
            longest_streak: streak.longest_streak,
            last_activity_date: streak.last_activity_date
          }
        }
      end
    end
  end
end