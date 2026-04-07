module Api
  module V1
    class RemediationsController < ApplicationController
      before_action :authenticate_user!

      def show
        topic = CGI.unescape(params[:topic].to_s)
        weakness = current_user.student_weaknesses.find_by(topic: topic)
        return head :no_content if weakness.nil?

        cache_key = Ai::RemediationEngine.cache_key_for(user_id: current_user.id, topic: topic, error_count: weakness.error_count)
        ai_content = AiContent.find_by(cache_key: cache_key, content_type: :remediation)

        if ai_content.present?
          return render json: {
            remediation: {
              topic: topic,
              body: ai_content.body,
              cache_key: ai_content.cache_key,
              generated_at: ai_content.generated_at,
              model_used: ai_content.model_used
            }
          }, status: :ok
        end

        return head :accepted if Ai::RemediationEngine.in_progress?(user_id: current_user.id, topic: topic)

        head :no_content
      end
    end
  end
end