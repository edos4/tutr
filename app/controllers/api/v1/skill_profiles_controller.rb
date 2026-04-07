module Api
  module V1
    class SkillProfilesController < ApplicationController
      before_action :authenticate_user!

      def show
        profile = current_user.skill_profile || current_user.create_skill_profile!(skill_data: {}, overall_level: :beginner)
        render json: {
          skill_profile: {
            overall_level: profile.overall_level,
            skill_data: profile.skill_data
          }
        }
      end
    end
  end
end