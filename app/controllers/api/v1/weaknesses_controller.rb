module Api
  module V1
    class WeaknessesController < ApplicationController
      before_action :authenticate_user!

      def index
        weaknesses = Progress::WeaknessAggregator.new(user: current_user).call
        render json: { weaknesses: weaknesses.map { |weakness| weakness_payload(weakness) } }
      end

      def by_course
        weaknesses = Progress::WeaknessAggregator.new(user: current_user, course_id: params[:course_id]).call
        render json: { weaknesses: weaknesses.map { |weakness| weakness_payload(weakness) } }
      end

      private

      def weakness_payload(weakness)
        {
          id: weakness.id,
          topic: weakness.topic,
          error_count: weakness.error_count,
          last_triggered_at: weakness.last_triggered_at
        }
      end
    end
  end
end