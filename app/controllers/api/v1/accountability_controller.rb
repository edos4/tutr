module Api
  module V1
    class AccountabilityController < ApplicationController
      before_action :authenticate_user!
      before_action :set_course

      def show
        unless current_user.enrollments.exists?(course: @course)
          return render_forbidden('You are not enrolled in this course')
        end

        render json: Accountability::ScheduleChecker.new(user: current_user, course: @course).call
      end

      private

      def set_course
        @course = Course.find(params[:id])
      end
    end
  end
end