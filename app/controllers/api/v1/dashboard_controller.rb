module Api
  module V1
    class DashboardController < ApplicationController
      before_action :authenticate_user!

      def show
        render json: Dashboard::StudentDashboardBuilder.new(user: current_user).call
      end
    end
  end
end