module Api
  module V1
    class AdaptiveController < ApplicationController
      before_action :authenticate_user!

      def show
        lesson = Lesson.find(params[:id])
        access = Enrollments::AccessChecker.new(user: current_user, lesson: lesson).call
        return render_forbidden(access[:reason]) unless access[:accessible]

        render json: {
          adaptive: Adaptive::DifficultyEngine.new(user: current_user, lesson: lesson).call
        }
      end
    end
  end
end